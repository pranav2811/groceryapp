"use strict";

/** All amounts here are in paise. Keep in sync with Bill in the app. */

/** GST percent of a category document. Categories without one are untaxed. */
function taxRate(category) {
  const rate = category?.taxRate;
  return typeof rate === "number" && rate > 0 && rate <= 100 ? rate : 0;
}

/** Reads the `settings/shop` document, which may not exist yet. */
function deliveryRule(settings) {
  const paise = (value, fallback) =>
    typeof value === "number" && value >= 0
      ? Math.round(value * 100)
      : fallback;
  return {
    fee: paise(settings?.deliveryFee, 0),
    // Null means that delivery is never free.
    freeFrom: settings ? paise(settings.freeDeliveryFrom, null) : null,
  };
}

function deliveryFee(itemsTotal, { fee, freeFrom }) {
  return freeFrom !== null && itemsTotal >= freeFrom ? 0 : fee;
}

/**
 * The bill for items priced with GST included. Tax is worked out of the
 * price, once per rate, and never added on top.
 */
function billFor(items, rule) {
  const amounts = new Map();
  for (const { price, quantity, taxRate: rate } of items) {
    const amount = Math.round(price * 100) * quantity;
    amounts.set(rate, (amounts.get(rate) ?? 0) + amount);
  }
  const taxes = [...amounts]
    .filter(([rate]) => rate > 0)
    .sort(([a], [b]) => a - b)
    .map(([rate, amount]) => {
      // Half of the tax goes to the state and half to the centre.
      const half = Math.round((amount * rate) / (2 * (100 + rate)));
      return { rate, taxable: amount - 2 * half, cgst: half, sgst: half };
    });
  const itemsTotal = [...amounts.values()].reduce((a, b) => a + b, 0);
  const fee = deliveryFee(itemsTotal, rule);
  return { itemsTotal, taxes, deliveryFee: fee, total: itemsTotal + fee };
}

/** The part of an order document that describes its bill, in rupees. */
const billFields = ({ taxes, deliveryFee: fee, total }) => ({
  taxes: taxes.map(({ rate, taxable, cgst, sgst }) => ({
    rate,
    taxable: taxable / 100,
    cgst: cgst / 100,
    sgst: sgst / 100,
  })),
  deliveryFee: fee / 100,
  total: total / 100,
});

module.exports = { billFields, billFor, deliveryRule, taxRate };
