"use strict";

const assert = require("node:assert/strict");
const { test } = require("node:test");
const { DAILY_LIMITS, countUse } = require("../limits");

const today = new Date("2026-03-05T10:00:00Z");

test("counts each kind on its own", () => {
  let usage = countUse(undefined, "orders", today);
  usage = countUse(usage, "orders", today);
  usage = countUse(usage, "payments", today);
  assert.deepEqual(usage, { day: "2026-03-05", orders: 2, payments: 1 });
});

test("stops at the limit and starts again the next day", () => {
  const full = { day: "2026-03-05", orders: DAILY_LIMITS.orders };
  assert.throws(() => countUse(full, "orders", today), {
    code: "resource-exhausted",
  });
  const tomorrow = new Date("2026-03-06T00:00:00Z");
  assert.equal(countUse(full, "orders", tomorrow).orders, 1);
});
