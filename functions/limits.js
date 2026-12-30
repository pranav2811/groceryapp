"use strict";

const { OrderError } = require("./orders");

/** How often one customer may do something each day. Raise with care. */
const DAILY_LIMITS = { orders: 20, payments: 40 };

/**
 * Counts one more use of `kind` and returns the new usage to save, or refuses
 * it. `usage` is what was saved last time, if anything.
 */
function countUse(usage, kind, now) {
  const day = now.toISOString().slice(0, 10);
  const today = usage?.day === day ? usage : { day };
  const count = today[kind] ?? 0;
  if (count >= DAILY_LIMITS[kind]) {
    throw new OrderError(
      "resource-exhausted",
      "You have reached today's limit. Try again tomorrow or call the shop.",
    );
  }
  return { ...today, [kind]: count + 1 };
}

module.exports = { DAILY_LIMITS, countUse };
