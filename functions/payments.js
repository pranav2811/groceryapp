"use strict";

const { OrderError } = require("./orders");

/** Razorpay takes payments from ₹1. Amounts are in paise. */
const MIN_AMOUNT = 100;

const COLLECTIONS = { cart: "orders", photo: "photo_orders" };

const OPEN_STATUSES = [
  "awaiting_payment",
  "pending",
  "confirmed",
  "out_for_delivery",
];

/** The collection for an order kind sent by the app. */
function collectionFor(kind) {
  if (!Object.hasOwn(COLLECTIONS, kind)) {
    throw new OrderError("invalid-argument", "Order type is not valid.");
  }
  return COLLECTIONS[kind];
}

/** What is still to be paid for an unpaid order, in paise. */
function amountDue({ status, total }) {
  if (!OPEN_STATUSES.includes(status)) {
    throw new OrderError(
      "failed-precondition",
      "This order can no longer be paid online.",
    );
  }
  const amount = Math.round(total * 100);
  if (!(amount >= MIN_AMOUNT)) {
    throw new OrderError(
      "failed-precondition",
      "The shop has not entered the total yet.",
    );
  }
  return amount;
}

/** Razorpay refuses a receipt it has seen, so every attempt gets its own. */
const receiptFor = (orderId, now) =>
  `${orderId.slice(0, 30)}-${now.toString(36)}`;

/** The successful one of the payments made for a Razorpay order, if any. */
function findPayment(payments) {
  const captured = payments.find((p) => p.status === "captured");
  if (!captured && payments.some((p) => p.status === "authorized")) {
    throw new OrderError(
      "failed-precondition",
      "Your last payment is still being confirmed. Check again in a minute.",
    );
  }
  return captured;
}

/** A small client for the Razorpay API. */
function razorpay(keyId, keySecret) {
  const credentials = Buffer.from(`${keyId}:${keySecret}`).toString("base64");
  const call = (path, options) =>
    fetch(`https://api.razorpay.com/v1/${path}`, {
      ...options,
      headers: {
        "Authorization": `Basic ${credentials}`,
        "Content-Type": "application/json",
      },
      signal: AbortSignal.timeout(15000),
    });
  const failure = async (response) =>
    new Error(`Razorpay ${response.status}: ${await response.text()}`);

  return {
    async createOrder(amount, receipt) {
      const response = await call("orders", {
        method: "POST",
        body: JSON.stringify({
          amount,
          currency: "INR",
          receipt,
          payment_capture: 1,
        }),
      });
      if (!response.ok) throw await failure(response);
      return (await response.json()).id;
    },

    /** Null when these keys do not know the order, as after leaving test mode. */
    async paymentsOf(razorpayOrderId) {
      const response = await call(`orders/${razorpayOrderId}/payments`);
      if (response.status === 400 || response.status === 404) return null;
      if (!response.ok) throw await failure(response);
      return (await response.json()).items ?? [];
    },
  };
}

module.exports = {
  amountDue,
  collectionFor,
  findPayment,
  razorpay,
  receiptFor,
};
