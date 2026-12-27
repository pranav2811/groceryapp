"use strict";

const assert = require("node:assert/strict");
const test = require("node:test");
const { billingMonth, isOwnPhoto, listText } = require("../list_reader");

/** A paragraph of one line, `size` high, turned by `angle` around 0,0. */
function paragraph(line, left, top, { size = 20, angle = 0 } = {}) {
  const turn = (x, y) => ({
    x: Math.round(x * Math.cos(angle) - y * Math.sin(angle)),
    y: Math.round(x * Math.sin(angle) + y * Math.cos(angle)),
  });
  let x = left;
  const texts = line.split(" ");
  return {
    words: texts.map((text, i) => {
      const right = x + text.length * 10;
      const vertices = [
        turn(x, top),
        turn(right, top),
        turn(right, top + size),
        turn(x, top + size),
      ];
      x = right + 10;
      const symbols = [...text].map((s) => ({ text: s }));
      symbols.at(-1).property = {
        detectedBreak: { type: i < texts.length - 1 ? "SPACE" : "LINE_BREAK" },
      };
      return { boundingBox: { vertices }, symbols };
    }),
  };
}

const page = (...paragraphs) => ({
  pages: [{ blocks: paragraphs.map((p) => ({ paragraphs: [p] })) }],
});

test("puts a column of quantities back beside its items", () => {
  const list = (options) =>
    page(
      paragraph("आलू", 20, 10, options),
      paragraph("doodh", 20, 50, options),
      paragraph("tata namak", 20, 90, options),
      paragraph("2 किलो", 300, 14, options),
      paragraph("1 ltr", 300, 46, options),
      paragraph("1", 300, 92, options),
    );
  const expected = "आलू 2 किलो\ndoodh 1 ltr\ntata namak 1";
  assert.equal(listText(list()), expected);
  assert.equal(listText(list({ angle: 0.15 })), expected);
  // A photo taken sideways.
  assert.equal(listText(list({ angle: Math.PI / 2 })), expected);
});

test("keeps close lines apart", () => {
  const annotation = page(
    paragraph("2 kg aloo", 20, 10),
    paragraph("1 kg pyaz", 24, 24),
    paragraph("dhaniya", 18, 40),
  );
  assert.equal(listText(annotation), "2 kg aloo\n1 kg pyaz\ndhaniya");
});

test("copes with photos without text", () => {
  assert.equal(listText(undefined), "");
  assert.equal(listText({ pages: [{}] }), "");
  assert.equal(listText({ text: "aloo\n" }), "aloo");
});

test("reads only photos the customer uploaded", () => {
  const url = (path, host = "firebasestorage.googleapis.com") =>
    `https://${host}/v0/b/shop.app/o/${path}?alt=media&token=t`;
  const isOwn = (value) => isOwnPhoto(value, "shop.app", "asha");
  assert.ok(isOwn(url("photo_orders%2Fasha%2F1.jpg")));
  assert.ok(
    isOwn(
      url("photo_orders%2Fasha%2F1.jpg", "firebasestorage.googleapis.com:443"),
    ),
  );
  for (const bad of [
    url("photo_orders%2Fravi%2F1.jpg"),
    url("photo_orders%2Fasha%2F..%2Fravi%2F1.jpg"),
    url("items%2Fasha%2F1.jpg"),
    url("photo_orders%2Fasha%2F1.jpg", "evil.example"),
    url("photo_orders%2Fasha%2F1.jpg").replace("shop.app", "other.app"),
    url("%E0%A4%A"),
    "http://169.254.169.254/",
    undefined,
  ]) {
    assert.equal(isOwn(bad), false, String(bad));
  }
});

test("counts months the way Google bills them", () => {
  assert.equal(billingMonth(new Date("2027-01-01T05:00:00Z")), "2026-12");
  assert.equal(billingMonth(new Date("2027-01-01T09:00:00Z")), "2027-01");
});
