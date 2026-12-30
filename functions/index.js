"use strict";

const { applicationDefault, initializeApp } = require("firebase-admin/app");
const { FieldValue, getFirestore } = require("firebase-admin/firestore");
const logger = require("firebase-functions/logger");
const { defineSecret } = require("firebase-functions/params");
const { setGlobalOptions } = require("firebase-functions/v2");
const { HttpsError, onCall, onRequest } = require("firebase-functions/v2/https");
const { billFields, billFor, deliveryRule, taxRate } = require("./bill");
const {
  OrderError,
  checkTotal,
  documentId,
  isSignatureValid,
  parseAddress,
  parseRequest,
  priceItems,
} = require("./orders");
const {
  FREE_PHOTOS_PER_MONTH,
  billingMonth,
  isOwnPhoto,
  listText,
} = require("./list_reader");
const { countUse } = require("./limits");
const {
  amountDue,
  collectionFor,
  findPayment,
  razorpay,
  receiptFor,
} = require("./payments");

const app = initializeApp();
// Keep in sync with Constants.functionsRegion in the app.
setGlobalOptions({ region: "asia-south1", maxInstances: 10 });

/**
 * Refuses calls that do not come from the real app. Off until App Check is set
 * up, see README. Set in `functions/.env` and read when deploying.
 */
const callable = { enforceAppCheck: process.env.ENFORCE_APP_CHECK === "true" };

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

const limitsRef = (uid) => getFirestore().collection("limits").doc(uid);

/**
 * Creates an order once. The client picks the order id, so a retry after a
 * lost response finds the first order and does not place a second one.
 *
 * `build` gets the customer's profile and a snapshot for each of `refs`, and
 * returns the fields of the order.
 */
function createOrder(uid, orderRef, refs, build) {
  const db = getFirestore();
  return db.runTransaction(async (transaction) => {
    const [existing, usage, user, ...rest] = await transaction.getAll(
      orderRef,
      limitsRef(uid),
      db.collection("users").doc(uid),
      ...refs,
    );
    if (existing.exists) {
      if (existing.get("userId") !== uid) {
        throw new OrderError("invalid-argument", "Order id is not valid.");
      }
      return { orderId: orderRef.id };
    }
    if (!user.exists) {
      throw new OrderError("failed-precondition", "Complete your profile first.");
    }
    const order = build(user, rest);
    transaction.set(limitsRef(uid), countUse(usage.data(), "orders", new Date()));
    transaction.create(orderRef, {
      ...order,
      userId: uid,
      paymentStatus: "pending",
      createdAt: FieldValue.serverTimestamp(),
    });
    return { orderId: orderRef.id };
  });
}

/**
 * Places a cart order. Prices, stock, GST and the delivery fee are read from
 * the database and never taken from the client.
 */
exports.placeOrder = onCall(
  callable,
  authenticated(async (uid, data) => {
    const { orderId, lines, address, paymentMethod, expectedTotal } =
      parseRequest(data);
    const db = getFirestore();
    const orderRef = db.collection("orders").doc(orderId);
    const productRefs = lines.map(({ category, productId }) =>
      db.doc(`inventory/${category}/items/${productId}`),
    );

    const names = [...new Set(lines.map((line) => line.category))];

    const refs = [
      db.doc("settings/shop"),
      ...names.map((name) => db.collection("inventory").doc(name)),
      ...productRefs,
    ];
    return createOrder(uid, orderRef, refs, (_, [settings, ...rest]) => {
      const categories = rest.slice(0, names.length);
      const rates = new Map(
        names.map((name, i) => [name, taxRate(categories[i].data())]),
      );
      const items = priceItems(
        lines,
        rest.slice(names.length).map((snapshot) => snapshot.data()),
      ).map((item) => ({ ...item, taxRate: rates.get(item.category) }));
      const bill = billFor(items, deliveryRule(settings.data()));
      checkTotal(bill.total, expectedTotal);
      return {
        items,
        ...billFields(bill),
        address,
        paymentMethod,
        status: paymentMethod === "upi" ? "awaiting_payment" : "pending",
      };
    });
  }),
);

/** Places an order from a photo that the customer has uploaded. */
exports.placePhotoOrder = onCall(
  callable,
  authenticated(async (uid, data) => {
    const orderId = documentId(data.orderId, "Order id");
    const address = parseAddress(data.address);
    const { imageUrl } = data;
    if (!isOwnPhoto(imageUrl, app.options.storageBucket, uid)) {
      throw new OrderError("invalid-argument", "The photo is not valid.");
    }
    const orderRef = getFirestore().collection("photo_orders").doc(orderId);
    return createOrder(uid, orderRef, [], (user) => ({
      userName: String(user.get("name") ?? ""),
      address,
      imageUrl,
      paymentMethod: "cod",
      status: "pending",
    }));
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
  callable,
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

/** One of the caller's own orders, of either kind. */
async function ownOrder(uid, data) {
  const id = documentId(data.orderId, "Order id");
  const collection = collectionFor(data.kind);
  const order = await getFirestore().collection(collection).doc(id).get();
  if (!order.exists || order.get("userId") !== uid) {
    throw new OrderError("not-found", "Order not found.");
  }
  return order;
}

/** Which order a Razorpay order pays for. An order can have several. */
const paymentRef = (razorpayOrderId) =>
  getFirestore()
    .collection("payments")
    .doc(documentId(razorpayOrderId, "Payment"));

/** Records a verified payment. Safe to call more than once. */
async function markPaid(orderRef, { id, amount }) {
  await getFirestore().runTransaction(async (transaction) => {
    const order = await transaction.get(orderRef);
    if (!order.exists || order.get("paymentStatus") === "paid") {
      if (order.get("razorpayPaymentId") !== id) {
        logger.error("Payment needs a refund", { id, order: orderRef.path });
      }
      return;
    }
    transaction.update(orderRef, {
      paymentMethod: "upi",
      paymentStatus: "paid",
      // The shop may have changed the total while the customer was paying.
      paidAmount: amount / 100,
      razorpayPaymentId: id,
      updatedAt: FieldValue.serverTimestamp(),
      // Leave a cancelled order cancelled; the shop sees it needs a refund.
      ...(order.get("status") === "awaiting_payment" && { status: "pending" }),
    });
  });
}

/** Every checkout asks Razorpay, so nobody may start them without end. */
const countPayment = (uid) =>
  getFirestore().runTransaction(async (transaction) => {
    const usage = await transaction.get(limitsRef(uid));
    transaction.set(
      limitsRef(uid),
      countUse(usage.data(), "payments", new Date()),
    );
  });

/**
 * Prepares the checkout for an unpaid order. Returns `{ paid: true }` instead
 * when an earlier payment turns out to have gone through.
 */
exports.createPayment = onCall(
  { ...callable, secrets: [keyId, keySecret] },
  authenticated(async (uid, data) => {
    const order = await ownOrder(uid, data);
    if (order.get("paymentStatus") === "paid") return { paid: true };
    await countPayment(uid);

    const publicKey = keyId.value().trim();
    const client = razorpay(publicKey, keySecret.value().trim());
    let razorpayOrderId = order.get("razorpayOrderId");
    if (razorpayOrderId) {
      const payments = await client.paymentsOf(razorpayOrderId);
      const payment = findPayment(payments ?? []);
      if (payment) {
        await markPaid(order.ref, payment);
        return { paid: true };
      }
      if (!payments) razorpayOrderId = null;
    }

    const amount = amountDue(order.data());
    if (!razorpayOrderId || order.get("razorpayAmount") !== amount) {
      razorpayOrderId = await client.createOrder(
        amount,
        receiptFor(order.id, Date.now()),
      );
      const batch = getFirestore().batch();
      batch.create(paymentRef(razorpayOrderId), {
        order: order.ref,
        userId: uid,
        amount,
        createdAt: FieldValue.serverTimestamp(),
      });
      batch.update(order.ref, { razorpayOrderId, razorpayAmount: amount });
      await batch.commit();
    }
    return { keyId: publicKey, razorpayOrderId, amount };
  }),
);

/** Called by the app right after checkout. */
exports.confirmPayment = onCall(
  { ...callable, secrets: [keySecret] },
  authenticated(async (uid, data) => {
    const payment = await paymentRef(data.razorpayOrderId).get();
    if (!payment.exists || payment.get("userId") !== uid) {
      throw new OrderError("not-found", "Payment not found.");
    }
    const payload = `${payment.id}|${data.paymentId}`;
    if (!isSignatureValid(payload, data.signature, keySecret.value().trim())) {
      throw new OrderError(
        "invalid-argument",
        "The payment could not be verified.",
      );
    }
    await markPaid(payment.get("order"), {
      id: String(data.paymentId),
      amount: payment.get("amount"),
    });
    return { paid: true };
  }),
);

/**
 * Called by Razorpay, for payments the app never got to confirm. Razorpay
 * does not accept webhook addresses with its own name in the domain.
 */
exports.paymentWebhook = onRequest(
  { secrets: [webhookSecret] },
  async (request, response) => {
    const signature = request.get("x-razorpay-signature");
    const secret = webhookSecret.value().trim();
    if (!isSignatureValid(request.rawBody, signature, secret)) {
      response.status(400).send("Bad signature");
      return;
    }
    const payment = request.body?.payload?.payment?.entity;
    if (request.body?.event === "payment.captured" && payment?.order_id) {
      const known = await paymentRef(payment.order_id).get();
      // The same Razorpay account may also take payments for other apps.
      if (known.exists) await markPaid(known.get("order"), payment);
      else logger.info("Not a payment of this app", payment.id);
    }
    response.send("ok");
  },
);
