"use strict";

const crypto = require("node:crypto");

/** Keep in sync with Cart.maxQuantity in the app. */
const MAX_QUANTITY = 50;
const MAX_LINES = 100;

/** A problem with a message that is safe to show to the customer. */
class OrderError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code;
  }
}

const invalid = (message) => new OrderError("invalid-argument", message);

/** Mirrors Product.parsePrice in the app. */
function parsePrice(raw) {
  if (typeof raw === "number") return raw;
  const match = String(raw ?? "").replaceAll(",", "").match(/\d+(\.\d+)?/);
  return match ? Number(match[0]) : 0;
}

function text(value, label, { required = true, max = 200 } = {}) {
  const result = typeof value === "string" ? value.trim() : "";
  if (required && !result) throw invalid(`${label} is missing.`);
  if (result.length > max) throw invalid(`${label} is too long.`);
  return result;
}

/** A Firestore document id supplied by the client. */
function documentId(value, label) {
  const id = text(value, label, { max: 1000 });
  if (id.includes("/") || id === "." || id === "..") {
    throw invalid(`${label} is not valid.`);
  }
  return id;
}

/** The map pin, if there is one. Bad coordinates are refused, not dropped. */
function mapPin(address) {
  const { lat, lng } = address ?? {};
  if (lat == null && lng == null) return {};
  const inRange = (value, limit) =>
    typeof value === "number" && Math.abs(value) <= limit;
  if (!inRange(lat, 90) || !inRange(lng, 180)) {
    throw invalid("The map pin is not valid.");
  }
  return { lat, lng };
}

/** Checks the request and keeps only the fields an order may contain. */
function parseRequest(data) {
  const { items, address, paymentMethod, expectedTotal } = data ?? {};
  if (!Array.isArray(items) || items.length === 0) {
    throw invalid("Your cart is empty.");
  }
  if (items.length > MAX_LINES) throw invalid("Your cart has too many items.");
  if (!["cod", "upi"].includes(paymentMethod)) {
    throw invalid("Choose how to pay.");
  }
  if (typeof expectedTotal !== "number") throw invalid("The total is missing.");

  const seen = new Set();
  const lines = items.map((item) => {
    const category = documentId(item?.category, "Category");
    const productId = documentId(item?.productId, "Product");
    const quantity = item.quantity;
    if (!Number.isInteger(quantity) || quantity < 1 || quantity > MAX_QUANTITY) {
      throw invalid(`Quantities must be between 1 and ${MAX_QUANTITY}.`);
    }
    const key = `${category}/${productId}`;
    if (seen.has(key)) throw invalid("Your cart lists an item twice.");
    seen.add(key);
    return { category, productId, quantity };
  });

  return {
    orderId: documentId(data.orderId, "Order id"),
    lines,
    paymentMethod,
    expectedTotal,
    address: {
      name: text(address?.name, "Name"),
      phone: text(address?.phone, "Phone number", { max: 15 }),
      flatHouseFloorBuilding: text(address?.flatHouseFloorBuilding, "Address"),
      areaSectorLocality: text(address?.areaSectorLocality, "Area"),
      nearbyLandmark: text(address?.nearbyLandmark, "Landmark", {
        required: false,
      }),
      type: text(address?.type, "Address type", { required: false, max: 20 }),
      ...mapPin(address),
    },
  };
}

/**
 * Prices the lines from catalogue documents. `products[i]` is the data for
 * `lines[i]`, or undefined when the product no longer exists.
 */
function priceItems(lines, products, expectedTotal) {
  const items = lines.map((line, i) => {
    const product = products[i];
    const name = String(product?.name ?? product?.Name ?? product?.title ?? "");
    const price = parsePrice(
      product?.price ??
        product?.productPrice ??
        product?.sellingPrice ??
        product?.salePrice ??
        product?.mrp,
    );
    if (!product || product.stock === false || !(price > 0)) {
      throw new OrderError(
        "failed-precondition",
        `${name || "An item"} is no longer available. Your cart was updated.`,
      );
    }
    return { ...line, name, price };
  });
  const paise = items.reduce(
    (sum, item) => sum + Math.round(item.price * 100) * item.quantity,
    0,
  );
  if (Math.abs(paise - Math.round(expectedTotal * 100)) > 1) {
    throw new OrderError(
      "failed-precondition",
      "Some prices have changed. Check your cart and order again.",
    );
  }
  return { items, total: paise / 100 };
}

/** Constant-time check of a hex HMAC-SHA256 signature. */
function isSignatureValid(payload, signature, secret) {
  const expected = crypto.createHmac("sha256", secret).update(payload).digest();
  const actual = Buffer.from(String(signature ?? ""), "hex");
  return (
    actual.length === expected.length &&
    crypto.timingSafeEqual(actual, expected)
  );
}

module.exports = {
  OrderError,
  documentId,
  isSignatureValid,
  parsePrice,
  parseRequest,
  priceItems,
};
