"use strict";

/** Runs the deployed functions against a small in-memory database. */

const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const Module = require("node:module");
const { beforeEach, test } = require("node:test");

const KEY_SECRET = "test-key-secret-0123";
const HOOK_SECRET = "test-hook-secret-0123";
const BUCKET = "shop.appspot.com";

let docs = {};

const snapshot = (ref) => ({
  id: ref.id,
  ref,
  exists: ref.path in docs,
  data: () => docs[ref.path],
  get: (field) => docs[ref.path]?.[field],
});
const doc = (path) => ({
  path,
  id: path.split("/").pop(),
  get: async () => snapshot(doc(path)),
  update: async (data) => Object.assign(docs[path], data),
});
/** Applies writes together at the end, as a transaction does. */
function writer() {
  const writes = [];
  return {
    create: (ref, data) =>
      writes.push(() => {
        assert.ok(!(ref.path in docs), `${ref.path} exists`);
        docs[ref.path] = data;
      }),
    set: (ref, data) => writes.push(() => (docs[ref.path] = data)),
    update: (ref, data) =>
      writes.push(() => Object.assign(docs[ref.path], data)),
    commit: async () => writes.forEach((write) => write()),
  };
}
const db = {
  doc,
  collection: (name) => ({ doc: (id) => doc(`${name}/${id}`) }),
  getAll: async (...refs) => refs.map(snapshot),
  batch: writer,
  async runTransaction(run) {
    const { commit, ...writes } = writer();
    const result = await run({
      ...writes,
      get: async (ref) => snapshot(ref),
      getAll: async (...refs) => refs.map(snapshot),
    });
    await commit();
    return result;
  },
};

const load = Module._load;
Module._load = (name, ...rest) => {
  if (name === "firebase-admin/app") {
    return { initializeApp: () => ({ options: { storageBucket: BUCKET } }) };
  }
  if (name === "firebase-admin/firestore") {
    return {
      getFirestore: () => db,
      FieldValue: { serverTimestamp: () => "now" },
    };
  }
  return load(name, ...rest);
};
process.env.RAZORPAY_KEY_ID = "rzp_test_key";
process.env.RAZORPAY_KEY_SECRET = `${KEY_SECRET}\r\n`;
process.env.RAZORPAY_WEBHOOK_SECRET = HOOK_SECRET;
const functions = require("../index");
Module._load = load;

let razorpayOrders = [];
global.fetch = async (url, options) => {
  assert.ok(url.startsWith("https://api.razorpay.com/v1/orders"), url);
  if (options.method !== "POST") {
    return { ok: true, status: 200, json: async () => ({ items: [] }) };
  }
  razorpayOrders.push(JSON.parse(options.body));
  const id = `order_${razorpayOrders.length}`;
  return { ok: true, status: 200, json: async () => ({ id }) };
};

const call = (name, uid, data) =>
  functions[name].run({ auth: uid && { uid }, data });
const refused = (promise, code) =>
  assert.rejects(promise, (error) => {
    assert.equal(error.code, code, error.stack);
    return true;
  });
const sign = (payload, secret) =>
  crypto.createHmac("sha256", secret).update(payload).digest("hex");

function webhook(body, secret = HOOK_SECRET) {
  const rawBody = JSON.stringify(body);
  return new Promise((resolve, reject) => {
    let code = 200;
    const response = {
      status(value) {
        code = value;
        return response;
      },
      send: () => resolve(code),
      setHeader() {},
      getHeader() {},
      on() {},
    };
    const request = {
      method: "POST",
      headers: {},
      rawBody,
      body,
      get: () => sign(rawBody, secret),
    };
    Promise.resolve(functions.paymentWebhook(request, response)).catch(reject);
  });
}

const address = {
  name: "Asha",
  phone: "9876543210",
  flatHouseFloorBuilding: "12B",
  areaSectorLocality: "Sector 62",
};
const cart = (changes = {}) => ({
  orderId: "o1",
  items: [{ category: "Pulses", productId: "dal", quantity: 1 }],
  expectedTotal: 150,
  paymentMethod: "cod",
  address,
  ...changes,
});
const photoOf = (uid) =>
  `https://firebasestorage.googleapis.com/v0/b/${BUCKET}/o/` +
  `${encodeURIComponent(`photo_orders/${uid}/1.jpg`)}?alt=media&token=t`;

beforeEach(() => {
  razorpayOrders = [];
  docs = {
    "users/asha": { name: "Asha", role: "customer" },
    "users/ravi": { name: "Ravi", role: "customer" },
    "settings/shop": { deliveryFee: 30, freeDeliveryFrom: 500 },
    "inventory/Pulses": { taxRate: 5 },
    "inventory/Pulses/items/dal": { name: "Dal", price: 120 },
  };
});

test("nothing works without signing in", async () => {
  for (const name of [
    "placeOrder",
    "placePhotoOrder",
    "readList",
    "createPayment",
    "confirmPayment",
  ]) {
    await refused(call(name, null, {}), "unauthenticated");
  }
});

test("an order gets its bill from the database", async () => {
  await call("placeOrder", "asha", cart());
  const order = docs["orders/o1"];
  assert.equal(order.total, 150);
  assert.equal(order.deliveryFee, 30);
  assert.equal(order.userId, "asha");
  assert.deepEqual(order.taxes, [
    { rate: 5, taxable: 114.28, cgst: 2.86, sgst: 2.86 },
  ]);
  await refused(
    call("placeOrder", "asha", cart({ orderId: "o2", expectedTotal: 1 })),
    "failed-precondition",
  );
  assert.equal("orders/o2" in docs, false);
});

test("a retry does not order twice, and ids cannot be taken over", async () => {
  await call("placeOrder", "asha", cart());
  await call("placeOrder", "asha", cart());
  assert.equal(docs["limits/asha"].orders, 1);
  await refused(call("placeOrder", "ravi", cart()), "invalid-argument");
  assert.equal(docs["orders/o1"].userId, "asha");
});

test("orders need a profile and are limited per day", async () => {
  await refused(call("placeOrder", "ghost", cart()), "failed-precondition");
  for (let i = 0; i < 20; i++) {
    await call("placeOrder", "asha", cart({ orderId: `a${i}` }));
  }
  const oneMore = { orderId: "p", address, imageUrl: photoOf("asha") };
  await refused(call("placePhotoOrder", "asha", oneMore), "resource-exhausted");
  await call("placeOrder", "ravi", cart());
});

test("photo orders take only the customer's own photo", async () => {
  for (const imageUrl of [
    photoOf("ravi"),
    "https://evil.example/1.jpg",
    { toString: () => photoOf("asha") },
    undefined,
  ]) {
    await refused(
      call("placePhotoOrder", "asha", { orderId: "p", address, imageUrl }),
      "invalid-argument",
    );
  }
  await call("placePhotoOrder", "asha", {
    orderId: "p",
    address,
    imageUrl: photoOf("asha"),
    total: 1,
    paymentStatus: "paid",
  });
  const order = docs["photo_orders/p"];
  assert.equal(order.userName, "Asha");
  assert.equal(order.paymentStatus, "pending");
  assert.equal("total" in order, false);
});

test("only the shop can have a list read", async () => {
  docs["photo_orders/p"] = { userId: "asha", listText: "2 kg atta" };
  await refused(
    call("readList", "asha", { orderId: "p" }),
    "permission-denied",
  );
  docs["users/owner"] = { role: "admin" };
  const { text } = await call("readList", "owner", { orderId: "p" });
  assert.equal(text, "2 kg atta");
});

test("a payment counts only with Razorpay's signature", async () => {
  await call("placeOrder", "asha", cart({ paymentMethod: "upi" }));
  const target = { kind: "cart", orderId: "o1" };
  await refused(call("createPayment", "ravi", target), "not-found");
  const { razorpayOrderId, amount } = await call(
    "createPayment",
    "asha",
    target,
  );
  assert.equal(amount, 15000);
  assert.equal(razorpayOrders[0].amount, 15000);

  const payment = { razorpayOrderId, paymentId: "pay_1" };
  const payload = `${razorpayOrderId}|pay_1`;
  const confirm = (uid, signature) =>
    call("confirmPayment", uid, { ...payment, signature });
  await refused(confirm("asha", sign(payload, "guess")), "invalid-argument");
  await refused(confirm("ravi", sign(payload, KEY_SECRET)), "not-found");
  assert.equal(docs["orders/o1"].paymentStatus, "pending");

  await confirm("asha", sign(payload, KEY_SECRET));
  assert.equal(docs["orders/o1"].paymentStatus, "paid");
  assert.equal(docs["orders/o1"].status, "pending");
  assert.deepEqual(await call("createPayment", "asha", target), { paid: true });
});

test("the webhook records payments and refuses forged calls", async () => {
  await call("placeOrder", "asha", cart({ paymentMethod: "upi" }));
  await call("createPayment", "asha", { kind: "cart", orderId: "o1" });
  const event = {
    event: "payment.captured",
    payload: {
      payment: { entity: { id: "pay_1", order_id: "order_1", amount: 15000 } },
    },
  };
  assert.equal(await webhook(event, "guess"), 400);
  assert.equal(docs["orders/o1"].paymentStatus, "pending");
  assert.equal(await webhook(event), 200);
  assert.equal(docs["orders/o1"].paymentStatus, "paid");
  assert.equal(docs["orders/o1"].paidAmount, 150);
});
