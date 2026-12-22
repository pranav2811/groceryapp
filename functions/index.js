"use strict";

const { initializeApp } = require("firebase-admin/app");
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

initializeApp();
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
