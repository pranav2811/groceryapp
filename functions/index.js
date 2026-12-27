"use strict";

const { applicationDefault, initializeApp } = require("firebase-admin/app");
const { FieldValue, getFirestore } = require("firebase-admin/firestore");
const logger = require("firebase-functions/logger");
const { defineSecret } = require("firebase-functions/params");
const { setGlobalOptions } = require("firebase-functions/v2");
const { HttpsError, onCall, onRequest } = require("firebase-functions/v2/https");
const {
  OrderError,
  documentId,
  isSignatureValid,
  parseRequest,
  priceItems,
} = require("./orders");
const {
  FREE_PHOTOS_PER_MONTH,
  billingMonth,
  isOwnPhoto,
  listText,
} = require("./list_reader");

const app = initializeApp();
// Keep in sync with Constants.functionsRegion in the app.
setGlobalOptions({ region: "asia-south1", maxInstances: 10 });

const keyId = defineSecret("RAZORPAY_KEY_ID");
const keySecret = defineSecret("RAZORPAY_KEY_SECRET");
const webhookSecret = defineSecret("RAZORPAY_WEBHOOK_SECRET");

/** Runs `handler(uid, data)` for signed-in callers and maps its errors. */
const authenticated = (handler) => async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in first.");
  try {
    return await handler(request.auth.uid, request.data ?? {});
  } catch (error) {
    if (error instanceof OrderError) {
      throw new HttpsError(error.code, error.message);
    }
    logger.error(error);
    throw new HttpsError("internal", "Something went wrong.");
  }
};

/**
 * Creates a cart order with prices and stock read from the catalogue, never
 * from the client. The client picks the order id, so a retry after a lost
 * response returns the first order rather than placing a second one.
 */
exports.placeOrder = onCall(
  authenticated(async (uid, data) => {
    const { orderId, lines, address, paymentMethod, expectedTotal } =
      parseRequest(data);
    const db = getFirestore();
    const orderRef = db.collection("orders").doc(orderId);
    const productRefs = lines.map(({ category, productId }) =>
      db.doc(`inventory/${category}/items/${productId}`),
    );

    return db.runTransaction(async (transaction) => {
      const [existing, ...products] = await transaction.getAll(
        orderRef,
        ...productRefs,
      );
      if (existing.exists) {
        if (existing.get("userId") !== uid) {
          throw new OrderError("invalid-argument", "Order id is not valid.");
        }
        return { orderId };
      }
      const { items, total } = priceItems(
        lines,
        products.map((snapshot) => snapshot.data()),
        expectedTotal,
      );
      transaction.create(orderRef, {
        userId: uid,
        items,
        total,
        address,
        paymentMethod,
        paymentStatus: "pending",
        status: paymentMethod === "upi" ? "awaiting_payment" : "pending",
        createdAt: FieldValue.serverTimestamp(),
      });
      return { orderId };
    });
  }),
);

/** Counts a photo, or refuses it once the free ones are used up. */
async function countPhoto() {
  const db = getFirestore();
  const ref = db.doc("usage/vision");
  const month = billingMonth(new Date());
  await db.runTransaction(async (transaction) => {
    const usage = await transaction.get(ref);
    const count = usage.get("month") === month ? usage.get("count") : 0;
    if (count >= FREE_PHOTOS_PER_MONTH) {
      throw new OrderError(
        "failed-precondition",
        "This month's free photo reads are used up. Type the list instead.",
      );
    }
    transaction.set(ref, { month, count: count + 1 });
  });
}

/** Sends a photo to Cloud Vision and returns its text. */
async function readPhoto(url) {
  const photo = await fetch(url, {
    redirect: "error",
    signal: AbortSignal.timeout(15000),
  });
  if (!photo.ok) throw new Error(`Photo download failed: ${photo.status}`);
  const bytes = Buffer.from(await photo.arrayBuffer());
  // Vision accepts requests of up to 10 MB, and base64 adds a third.
  if (bytes.length > 7 * 1024 * 1024) {
    throw new OrderError(
      "failed-precondition",
      "This photo is too large to read. Type the list instead.",
    );
  }
  const { access_token: token } = await applicationDefault().getAccessToken();
  const response = await fetch(
    "https://vision.googleapis.com/v1/images:annotate",
    {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        requests: [
          {
            image: { content: bytes.toString("base64") },
            features: [{ type: "DOCUMENT_TEXT_DETECTION" }],
          },
        ],
      }),
      signal: AbortSignal.timeout(30000),
    },
  );
  const body = await response.json();
  const error = body.error ?? body.responses?.[0]?.error;
  if (error) {
    const isOff = error.details?.some((d) => d.reason === "SERVICE_DISABLED");
    if (isOff) {
      throw new OrderError(
        "failed-precondition",
        "Turn on the Cloud Vision API for this project first.",
      );
    }
    throw new Error(`Vision ${error.code}: ${error.message}`);
  }
  return listText(body.responses?.[0]?.fullTextAnnotation);
}

/**
 * Reads the handwritten list of a photo order, for admins. The text is saved
 * with the order, so that each photo is only ever read once.
 */
exports.readList = onCall(
  authenticated(async (uid, data) => {
    const db = getFirestore();
    const id = documentId(data.orderId, "Order id");
    const [user, order] = await db.getAll(
      db.collection("users").doc(uid),
      db.collection("photo_orders").doc(id),
    );
    if (user.get("role") !== "admin") {
      throw new OrderError("permission-denied", "Only the shop can do this.");
    }
    if (!order.exists) throw new OrderError("not-found", "Order not found.");
    const saved = order.get("listText");
    if (typeof saved === "string") return { text: saved };

    const url = order.get("imageUrl");
    if (!isOwnPhoto(url, app.options.storageBucket, order.get("userId"))) {
      throw new OrderError("failed-precondition", "This photo cannot be read.");
    }
    await countPhoto();
    const text = await readPhoto(url);
    await order.ref.update({ listText: text });
    return { text };
  }),
);

/** Returns the caller's order if it is still waiting to be paid. */
async function unpaidOrder(uid, data) {
  const id = documentId(data.orderId, "Order id");
  const snapshot = await getFirestore().collection("orders").doc(id).get();
  if (!snapshot.exists || snapshot.get("userId") !== uid) {
    throw new OrderError("not-found", "Order not found.");
  }
  if (snapshot.get("status") !== "awaiting_payment") {
    throw new OrderError(
      "failed-precondition",
      "This order is not waiting for a payment.",
    );
  }
  return snapshot;
}

/** Opens a Razorpay order, or returns the one from an earlier attempt. */
exports.createPayment = onCall(
  { secrets: [keyId, keySecret] },
  authenticated(async (uid, data) => {
    const order = await unpaidOrder(uid, data);
    const amount = Math.round(order.get("total") * 100);
    let razorpayOrderId = order.get("razorpayOrderId");
    if (!razorpayOrderId) {
      const credentials = `${keyId.value()}:${keySecret.value()}`;
      const response = await fetch("https://api.razorpay.com/v1/orders", {
        method: "POST",
        headers: {
          "Authorization": `Basic ${Buffer.from(credentials).toString("base64")}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          amount,
          currency: "INR",
          receipt: order.id.slice(0, 40),
          payment_capture: 1,
        }),
        signal: AbortSignal.timeout(15000),
      });
      if (!response.ok) {
        throw new Error(`Razorpay ${response.status}: ${await response.text()}`);
      }
      razorpayOrderId = (await response.json()).id;
      await order.ref.update({ razorpayOrderId });
    }
    return { keyId: keyId.value(), razorpayOrderId, amount };
  }),
);

/** Records a verified payment. Safe to call more than once. */
async function markPaid(orderRef, paymentId) {
  await getFirestore().runTransaction(async (transaction) => {
    const order = await transaction.get(orderRef);
    if (order.get("paymentStatus") === "paid") return;
    transaction.update(orderRef, {
      paymentStatus: "paid",
      razorpayPaymentId: paymentId,
      updatedAt: FieldValue.serverTimestamp(),
      // Leave a cancelled order cancelled; the shop sees it needs a refund.
      ...(order.get("status") === "awaiting_payment" && { status: "pending" }),
    });
  });
}

/** Called by the app right after checkout. */
exports.confirmPayment = onCall(
  { secrets: [keySecret] },
  authenticated(async (uid, data) => {
    const id = documentId(data.orderId, "Order id");
    const order = await getFirestore().collection("orders").doc(id).get();
    const razorpayOrderId = order.get("razorpayOrderId");
    if (!order.exists || order.get("userId") !== uid || !razorpayOrderId) {
      throw new OrderError("not-found", "Order not found.");
    }
    const payload = `${razorpayOrderId}|${data.paymentId}`;
    if (!isSignatureValid(payload, data.signature, keySecret.value())) {
      throw new OrderError(
        "invalid-argument",
        "The payment could not be verified.",
      );
    }
    await markPaid(order.ref, String(data.paymentId));
    return { paid: true };
  }),
);

/** Called by Razorpay, for payments the app never got to confirm. */
exports.razorpayWebhook = onRequest(
  { secrets: [webhookSecret] },
  async (request, response) => {
    const signature = request.get("x-razorpay-signature");
    if (!isSignatureValid(request.rawBody, signature, webhookSecret.value())) {
      response.status(400).send("Bad signature");
      return;
    }
    const payment = request.body?.payload?.payment?.entity;
    if (request.body?.event === "payment.captured" && payment?.order_id) {
      const matches = await getFirestore()
        .collection("orders")
        .where("razorpayOrderId", "==", payment.order_id)
        .limit(1)
        .get();
      if (matches.empty) logger.warn("No order for payment", payment.id);
      else await markPaid(matches.docs[0].ref, payment.id);
    }
    response.send("ok");
  },
);
