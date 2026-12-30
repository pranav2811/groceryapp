"use strict";

/** What Cloud Vision reads free of charge each month. */
const FREE_PHOTOS_PER_MONTH = 1000;
const MAX_TEXT_LENGTH = 5000;

/** Google counts billing months in Pacific time. Returns e.g. `2026-12`. */
function billingMonth(now) {
  const parts = new Intl.DateTimeFormat("en-US", {
    timeZone: "America/Los_Angeles",
    year: "numeric",
    month: "2-digit",
  }).formatToParts(now);
  const part = (type) => parts.find((p) => p.type === type).value;
  return `${part("year")}-${part("month")}`;
}

/**
 * Whether `url` is a photo that customer `uid` uploaded to our own bucket. The
 * app writes the URL into the order, so it cannot be trusted as it is.
 */
function isOwnPhoto(url, bucket, uid) {
  if (typeof url !== "string" || url.length > 1000) return false;
  try {
    const { protocol, host, pathname } = new URL(url);
    const prefix = `/v0/b/${bucket}/o/`;
    if (
      protocol !== "https:" ||
      host !== "firebasestorage.googleapis.com" ||
      !pathname.startsWith(prefix)
    ) {
      return false;
    }
    const path = decodeURIComponent(pathname.slice(prefix.length));
    const [folder, owner, file, ...rest] = path.split("/");
    return (
      folder === "photo_orders" && owner === uid && !!file && !rest.length
    );
  } catch {
    return false;
  }
}

/** The angle of the writing, from the top edges of the longer words. */
function angleOf(words) {
  let x = 0;
  let y = 0;
  for (const { boundingBox } of words) {
    const [a, b] = boundingBox.vertices;
    x += (b.x ?? 0) - (a.x ?? 0);
    y += (b.y ?? 0) - (a.y ?? 0);
  }
  return Math.atan2(y, x);
}

/** Splits paragraphs into pieces of text that each sit on one line. */
function piecesOf(words, angle) {
  const cos = Math.cos(-angle);
  const sin = Math.sin(-angle);
  const pieces = [];
  let piece = null;
  for (const word of words) {
    piece ??= { text: "", left: Infinity, right: -Infinity, tops: [], bottoms: [] };
    const corners = word.boundingBox.vertices.map(({ x = 0, y = 0 }) => ({
      x: x * cos - y * sin,
      y: x * sin + y * cos,
    }));
    const xs = corners.map((c) => c.x);
    const ys = corners.map((c) => c.y);
    piece.left = Math.min(piece.left, ...xs);
    piece.right = Math.max(piece.right, ...xs);
    piece.tops.push(Math.min(...ys));
    piece.bottoms.push(Math.max(...ys));
    let ended = word.isLast;
    for (const symbol of word.symbols ?? []) {
      piece.text += symbol.text ?? "";
      const type = symbol.property?.detectedBreak?.type;
      if (type === "SPACE" || type === "SURE_SPACE") piece.text += " ";
      if (type === "EOL_SURE_SPACE" || type === "LINE_BREAK") ended = true;
    }
    if (ended) {
      pieces.push(piece);
      piece = null;
    }
  }
  const mean = (values) => values.reduce((a, b) => a + b, 0) / values.length;
  return pieces.map(({ tops, bottoms, ...rest }) => ({
    ...rest,
    top: mean(tops),
    bottom: mean(bottoms),
  }));
}

/**
 * The text of a Cloud Vision `fullTextAnnotation`, one list item per line.
 * Vision reads a list with quantities in their own column one column at a
 * time; this puts each quantity back beside its item.
 */
function listText(annotation) {
  const rows = [];
  for (const page of annotation?.pages ?? []) {
    const words = (page.blocks ?? [])
      .flatMap((block) => block.paragraphs ?? [])
      .flatMap(({ words = [] }) =>
        words.map((word, i) => ({ ...word, isLast: i === words.length - 1 })),
      )
      .filter((word) => word.boundingBox?.vertices?.length === 4);
    if (!words.length) continue;
    const pageRows = [];
    const pieces = piecesOf(words, angleOf(words));
    pieces.sort((a, b) => a.top + a.bottom - b.top - b.bottom);
    for (const piece of pieces) {
      const row = pageRows.find((others) =>
        others.every((other) => {
          const shared =
            Math.min(piece.bottom, other.bottom) - Math.max(piece.top, other.top);
          const height = Math.min(
            piece.bottom - piece.top,
            other.bottom - other.top,
          );
          const isBeside =
            piece.left >= other.right - height / 2 ||
            piece.right <= other.left + height / 2;
          return isBeside && shared > height / 2;
        }),
      );
      if (row) row.push(piece);
      else pageRows.push([piece]);
    }
    rows.push(...pageRows);
  }
  const text = rows
    .map((row) =>
      row
        .sort((a, b) => a.left - b.left)
        .map((piece) => piece.text.trim())
        .join(" ")
        .trim(),
    )
    .filter(Boolean)
    .join("\n");
  return (text || (annotation?.text ?? "").trim()).slice(0, MAX_TEXT_LENGTH);
}

module.exports = { FREE_PHOTOS_PER_MONTH, billingMonth, isOwnPhoto, listText };
