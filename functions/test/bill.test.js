"use strict";

const assert = require("node:assert/strict");
const { test } = require("node:test");
const { billFields, billFor, deliveryRule, taxRate } = require("../bill");

const rule = deliveryRule({ deliveryFee: 30, freeDeliveryFrom: 500 });
const item = (price, quantity, rate) => ({ price, quantity, taxRate: rate });

test("takes GST out of the price and adds delivery", () => {
  const bill = billFor([item(120, 1, 5), item(60, 2, 0), item(118, 1, 18)], rule);
  assert.deepEqual(billFields(bill), {
    taxes: [
      { rate: 5, taxable: 114.28, cgst: 2.86, sgst: 2.86 },
      { rate: 18, taxable: 100, cgst: 9, sgst: 9 },
    ],
    deliveryFee: 30,
    total: 388,
  });
});

test("the parts always add up to the price", () => {
  for (const rate of [5, 12, 18, 40]) {
    for (let price = 0.01; price < 30; price += 0.37) {
      const { itemsTotal, taxes } = billFor([item(price, 3, rate)], rule);
      const [{ taxable, cgst, sgst }] = taxes;
      assert.equal(taxable + cgst + sgst, itemsTotal);
      assert.equal(cgst, sgst);
    }
  }
});

test("delivery is free from the threshold on", () => {
  const fee = (total, r = rule) => billFor([item(total, 1, 0)], r).deliveryFee;
  assert.equal(fee(499.99), 3000);
  assert.equal(fee(500), 0);
  assert.equal(fee(9000, deliveryRule({ deliveryFee: 30 })), 3000);
  assert.equal(fee(10, deliveryRule(undefined)), 0);
  assert.equal(fee(10, deliveryRule({ deliveryFee: "30" })), 0);
});

test("ignores tax rates that make no sense", () => {
  assert.equal(taxRate({ taxRate: 5 }), 5);
  for (const category of [undefined, {}, { taxRate: "5" }, { taxRate: -5 }]) {
    assert.equal(taxRate(category), 0);
  }
});
