const { test } = require("node:test");
const assert = require("node:assert/strict");
const { measureWidth, layout } = require("./story-layout.cjs");

test("text width matches the panel and its padding", () => {
  assert.deepEqual(measureWidth({ safeWidth: 1524 }), { panelWidth: 560, textWidth: 508 });
  assert.deepEqual(measureWidth({ safeWidth: 320 }), { panelWidth: 296, textWidth: 244 });
});
test("roomy layout keeps the complete text visible", () => {
  const r = layout({ safeWidth: 1524, safeHeight: 764, textHeight: 60 });
  assert.equal(r.scroll, "none");
  assert.equal(r.shownBody, r.bodyHeight);
  assert.equal(r.stacked, false);
});
test("long text scrolls while actions remain outside the body", () => {
  const r = layout({ safeWidth: 750, safeHeight: 381, textHeight: 300 });
  assert.equal(r.scroll, "body");
  assert.ok(r.panelHeight <= 381 - 24);
  assert.ok(r.shownBody < r.bodyHeight);
});
test("narrow layouts stack controls and allow whole-panel scrolling", () => {
  const r = layout({ safeWidth: 320, safeHeight: 240, textHeight: 120 });
  assert.equal(r.stacked, true);
  assert.equal(r.scroll, "panel");
  assert.ok(r.contentHeight > r.panelHeight);
});
test("invalid dimensions and unusable controls are rejected", () => {
  assert.throws(() => measureWidth({ safeWidth: 20 }), RangeError);
  assert.throws(() => layout({ safeWidth: 320, safeHeight: 0, textHeight: 10 }), RangeError);
  assert.throws(() => layout({ safeWidth: 320, safeHeight: 400, textHeight: NaN }), RangeError);
  assert.throws(() => layout({ safeWidth: 320, safeHeight: 400, textHeight: 30, buttonWidths: [400, 44, 44] }), RangeError);
});
