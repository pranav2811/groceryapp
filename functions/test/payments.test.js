"use strict";

const assert = require("node:assert/strict");
const test = require("node:test");
const {
  amountDue,
  collectionFor,
  findPayment,
  receiptFor,
} = require("../payments");

test("knows both kinds of orders and no others", () => {
  assert.equal(collectionFor("cart"), "orders");
  assert.equal(collectionFor("photo"), "photo_orders");
  for (const kind of [undefined, "users", "constructor"]) {
    assert.throws(() => collectionFor(kind), { code: "invalid-argument" });
  }
});

test("open orders with a total can be paid", () => {
  assert.equal(amountDue({ status: "awaiting_payment", total: 348.5 }), 34850);
  assert.equal(amountDue({ status: "out_for_delivery", total: 0.29 + 1 }), 129);
  for (const order of [
    { status: "delivered", total: 100 },
    { status: "cancelled", total: 100 },
    { status: "pending" },
    { status: "pending", total: 0.5 },
    { status: "pending", total: "free" },
  ]) {
    assert.throws(() => amountDue(order), { code: "failed-precondition" });
  }
});

test("receipts differ between attempts and stay short", () => {
  const id = "x".repeat(60);
  const now = Date.now();
  assert.notEqual(receiptFor(id, now), receiptFor(id, now + 1));
  assert.ok(receiptFor(id, now).length <= 40);
});

test("finds the payment that went through", () => {
  const captured = { id: "pay_2", status: "captured" };
  assert.equal(findPayment([{ status: "failed" }, captured]), captured);
  assert.equal(findPayment([{ status: "failed" }]), undefined);
  assert.throws(() => findPayment([{ status: "authorized" }]), {
    code: "failed-precondition",
  });
});
