"use strict";

const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const { test } = require("node:test");
const {
  checkTotal,
  isSignatureValid,
  parsePrice,
  parseRequest,
  priceItems,
} = require("../orders");

const request = (changes = {}) => ({
  orderId: "o1",
  items: [{ category: "Dairy", productId: "milk", quantity: 2 }],
  expectedTotal: 60,
  paymentMethod: "cod",
  address: {
    name: "Asha",
    phone: "9876543210",
    flatHouseFloorBuilding: "12B",
    areaSectorLocality: "Sector 62",
  },
  ...changes,
});

test("parses prices like the app does", () => {
  assert.equal(parsePrice(49), 49);
  assert.equal(parsePrice("₹1,249.50"), 1249.5);
  assert.equal(parsePrice("Rs. 99"), 99);
  assert.equal(parsePrice(undefined), 0);
});

test("keeps only known fields", () => {
  const parsed = parseRequest(
    request({
      items: [{ category: "Dairy", productId: "milk", quantity: 1, price: 1 }],
      status: "delivered",
    }),
  );
  assert.deepEqual(parsed.lines, [
    { category: "Dairy", productId: "milk", quantity: 1 },
  ]);
  assert.equal("status" in parsed, false);
});

test("rejects malformed requests", () => {
  const line = { category: "Dairy", productId: "milk", quantity: 1 };
  for (const changes of [
    { items: [] },
    { items: [null] },
    { items: [{ ...line, quantity: 0 }] },
    { items: [{ ...line, quantity: 1.5 }] },
    { items: [{ ...line, quantity: 51 }] },
    { items: [{ ...line, productId: "a/b" }] },
    { items: [line, line] },
    { paymentMethod: "free" },
    { address: undefined },
    { orderId: "" },
    { expectedTotal: "60" },
  ]) {
    assert.throws(() => parseRequest(request(changes)), {
      code: "invalid-argument",
    });
  }
  assert.throws(() => parseRequest(undefined), { code: "invalid-argument" });
});

test("keeps a valid map pin and refuses a broken one", () => {
  const { address } = request();
  const pinned = (pin) =>
    parseRequest(request({ address: { ...address, ...pin } })).address;
  assert.equal(pinned({ lat: 28.56, lng: 77.33 }).lat, 28.56);
  assert.equal("lat" in pinned({}), false);
  for (const pin of [
    { lat: 91, lng: 0 },
    { lat: 28.56 },
    { lat: "28.56", lng: "77.33" },
    { lat: NaN, lng: 0 },
  ]) {
    assert.throws(() => pinned(pin), { code: "invalid-argument" });
  }
});

test("prices items from the catalogue", () => {
  const { lines } = parseRequest(request());
  const items = priceItems(lines, [{ name: "Milk", price: "₹30" }]);
  assert.deepEqual(items, [
    { category: "Dairy", productId: "milk", quantity: 2, name: "Milk", price: 30 },
  ]);
});

test("refuses stale totals and unavailable products", () => {
  const { lines } = parseRequest(request());
  const milk = { name: "Milk", price: 30 };
  const stale = { code: "failed-precondition" };
  assert.throws(() => checkTotal(6000, 2), stale);
  assert.doesNotThrow(() => checkTotal(6000, 60));
  assert.throws(() => priceItems(lines, [{ ...milk, stock: false }]), stale);
  assert.throws(() => priceItems(lines, [undefined]), stale);
});

test("refuses phone numbers that are not numbers", () => {
  const { address } = request();
  const withPhone = (phone) => () =>
    parseRequest(request({ address: { ...address, phone } }));
  assert.doesNotThrow(withPhone("+919876543210"));
  for (const phone of ["*#21#987654", "98765", "9876543210;ext=1"]) {
    assert.throws(withPhone(phone), { code: "invalid-argument" });
  }
});

test("verifies signatures", () => {
  const secret = "a-long-enough-secret";
  const sign = (key) =>
    crypto.createHmac("sha256", key).update("a|b").digest("hex");
  assert.equal(isSignatureValid("a|b", sign(secret), secret), true);
  assert.equal(isSignatureValid("a|c", sign(secret), secret), false);
  assert.equal(isSignatureValid("a|b", "", secret), false);
  assert.equal(isSignatureValid("a|b", undefined, secret), false);
  // Signed correctly, but with a secret that anyone could try.
  for (const weak of ["", "x", "placeholder"]) {
    assert.throws(() => isSignatureValid("a|b", sign(weak), weak));
  }
  assert.throws(() => isSignatureValid("a|b", sign(""), undefined));
});
