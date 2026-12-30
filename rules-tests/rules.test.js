"use strict";

/** Tries what the security rules must stop. Needs the Firebase emulators. */

const { readFileSync } = require("node:fs");
const path = require("node:path");
const { after, before, beforeEach, test } = require("node:test");
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require("@firebase/rules-unit-testing");
const {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
} = require("firebase/firestore");
const { getBytes, ref, uploadBytes } = require("firebase/storage");

const file = (name) => readFileSync(path.join(__dirname, "..", name), "utf8");

let env;
const as = (uid) =>
  (uid ? env.authenticatedContext(uid) : env.unauthenticatedContext())
    .firestore();
const files = (uid) => env.authenticatedContext(uid).storage();

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-shop",
    firestore: { rules: file("firestore.rules") },
    storage: { rules: file("storage.rules") },
  });
});
after(() => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const order = {
      userId: "asha",
      total: 150,
      status: "pending",
      paymentStatus: "pending",
    };
    await setDoc(doc(db, "users/owner"), { name: "Shop", role: "admin" });
    await setDoc(doc(db, "users/asha"), { name: "Asha", role: "customer" });
    await setDoc(doc(db, "orders/open"), order);
    await setDoc(doc(db, "orders/paid"), { ...order, paymentStatus: "paid" });
    await setDoc(doc(db, "orders/done"), { ...order, status: "delivered" });
    await setDoc(doc(db, "photo_orders/list"), { ...order, total: 90 });
    await setDoc(doc(db, "inventory/Pulses/items/dal"), { price: 120 });
    await setDoc(doc(db, "limits/asha"), { day: "2026-03-05", orders: 20 });
    await setDoc(doc(db, "payments/order_1"), { userId: "asha" });
  });
});

test("strangers see nothing", async () => {
  for (const target of ["users/asha", "orders/open", "settings/shop"]) {
    await assertFails(getDoc(doc(as(null), target)));
  }
});

test("customers see only their own data", async () => {
  await assertSucceeds(getDoc(doc(as("asha"), "orders/open")));
  await assertFails(getDoc(doc(as("ravi"), "orders/open")));
  await assertFails(getDoc(doc(as("ravi"), "users/asha")));
  await assertFails(getDocs(collection(as("asha"), "orders")));
  await assertSucceeds(
    getDocs(
      query(collection(as("asha"), "orders"), where("userId", "==", "asha")),
    ),
  );
});

test("nobody can make themselves an admin", async () => {
  const profile = {
    name: "Ravi",
    email: "",
    phone: "9876543210",
    createdAt: serverTimestamp(),
  };
  const mine = doc(as("ravi"), "users/ravi");
  await assertFails(setDoc(mine, { ...profile, role: "admin" }));
  await assertFails(setDoc(mine, { ...profile, role: "customer", vip: true }));
  await assertSucceeds(setDoc(mine, { ...profile, role: "customer" }));
  await assertFails(updateDoc(mine, { role: "admin" }));
  await assertFails(updateDoc(mine, { name: "x".repeat(201) }));
  await assertFails(updateDoc(mine, { addresses: Array(11).fill({}) }));
  await assertSucceeds(updateDoc(mine, { name: "Ravi K", addresses: [{}] }));
});

test("customers cannot write orders, prices or limits", async () => {
  const db = as("asha");
  const order = { userId: "asha", status: "pending", total: 1 };
  await assertFails(setDoc(doc(db, "orders/new"), order));
  await assertFails(setDoc(doc(db, "photo_orders/new"), order));
  await assertFails(updateDoc(doc(db, "orders/open"), { total: 1 }));
  await assertFails(
    updateDoc(doc(db, "orders/open"), { paymentStatus: "paid" }),
  );
  await assertFails(
    updateDoc(doc(db, "inventory/Pulses/items/dal"), { price: 1 }),
  );
  await assertFails(setDoc(doc(db, "settings/shop"), { deliveryFee: 0 }));
  await assertFails(deleteDoc(doc(db, "limits/asha")));
  await assertFails(getDoc(doc(db, "payments/order_1")));
});

test("customers can cancel open, unpaid orders only", async () => {
  const cancel = (id) =>
    updateDoc(doc(as("asha"), `orders/${id}`), { status: "cancelled" });
  await assertFails(cancel("paid"));
  await assertFails(cancel("done"));
  await assertSucceeds(cancel("open"));
});

test("the shop moves open orders, and finished ones stay", async () => {
  const db = as("owner");
  const open = doc(db, "orders/open");
  await assertFails(
    updateDoc(open, { status: "confirmed", paymentStatus: "paid" }),
  );
  await assertFails(updateDoc(open, { total: 1 }));
  await assertSucceeds(updateDoc(open, { status: "confirmed" }));
  await assertSucceeds(
    updateDoc(open, { status: "delivered", paymentStatus: "paid" }),
  );
  await assertFails(updateDoc(open, { status: "confirmed" }));
});

test("the shop sets fees and list totals within limits", async () => {
  const db = as("owner");
  const settings = doc(db, "settings/shop");
  await assertSucceeds(
    setDoc(settings, { deliveryFee: 30, freeDeliveryFrom: 500 }),
  );
  await assertFails(setDoc(settings, { deliveryFee: -1 }));
  await assertFails(setDoc(settings, { deliveryFee: 30, other: 1 }));
  const list = doc(db, "photo_orders/list");
  const bill = { listText: "2 kg atta", total: 120, deliveryFee: 30 };
  await assertSucceeds(updateDoc(list, bill));
  await assertFails(updateDoc(list, { ...bill, total: 0 }));
});

test("photos are private, and only photos can be uploaded", async () => {
  const jpeg = { contentType: "image/jpeg" };
  const bytes = new Uint8Array(10);
  const mine = ref(files("asha"), `photo_orders/asha/${Date.now()}.jpg`);
  await assertSucceeds(uploadBytes(mine, bytes, jpeg));
  await assertSucceeds(getBytes(mine));
  await assertSucceeds(getBytes(ref(files("owner"), mine.fullPath)));
  await assertFails(getBytes(ref(files("ravi"), mine.fullPath)));
  const other = (target, type = "image/jpeg") =>
    uploadBytes(ref(files("asha"), target), bytes, { contentType: type });
  await assertFails(other("photo_orders/ravi/1.jpg"));
  await assertFails(other("photo_orders/asha/1.svg", "image/svg+xml"));
  await assertFails(other("items/dal/1.jpg"));
});
