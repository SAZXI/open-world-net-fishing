const { test } = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { join } = require("node:path");
const { formatPreview, formatMeasurement } = require("./localization-model.js");

test("English and German use complete singular and plural messages", () => {
  assert.equal(formatPreview("en", 0).selection, "No fish selected.");
  assert.equal(formatPreview("en", 1).selection, "1 fish selected.");
  assert.equal(formatPreview("de", 2).selection, "2 Fische ausgewählt.");
  assert.equal(formatPreview("de", 1).selection, "1 Fisch ausgewählt.");
});
test("Arabic preview uses RTL and distinct dual and few forms", () => {
  assert.equal(formatPreview("ar", 2).direction, "rtl");
  assert.equal(formatPreview("ar", 2).selection, "تم اختيار سمكتين.");
  assert.equal(formatPreview("ar", 3).selection, `تم اختيار ${new Intl.NumberFormat("ar").format(3)} أسماك.`);
});
test("sale values use locale formatting without changing the underlying amount", () => {
  assert.equal(formatPreview("en", 2).total, "Sale value: 2,468 coins");
  assert.equal(formatPreview("de", 2).total, "Verkaufswert: 2.468 Münzen");
  assert.ok(formatPreview("ar", 2).total.includes(new Intl.NumberFormat("ar").format(2468)));
});
test("unsupported inputs are rejected", () => {
  assert.throws(() => formatPreview("fr", 1), RangeError);
  for (const count of [-1, 10001, 1.5, NaN]) assert.throws(() => formatPreview("en", count), RangeError);
});

test("Arabic boundary counts use the locale category and formatted value", () => {
  const cases = [[0, "zero"], [1, "one"], [2, "two"], [10, "few"], [11, "many"],
    [99, "many"], [100, "other"], [101, "other"], [102, "other"], [103, "few"]];
  for (const [count, category] of cases) {
    const result = formatPreview("ar", count);
    assert.equal(result.category, category);
    if (count >= 3) assert.ok(result.selection.includes(new Intl.NumberFormat("ar").format(count)));
  }
});

test("unit labels and plural selection share the displayed precision", () => {
  const rounded = formatMeasurement("en", 1.04, 0);
  assert.equal(rounded.value, "1 kilogram");
  assert.equal(rounded.category, "one");
  assert.equal(rounded.defaultCategory, "other");
  const padded = formatMeasurement("en", 1, 1);
  assert.equal(padded.value, "1.0 kilograms");
  assert.equal(padded.category, "other");
  assert.equal(padded.defaultCategory, "one");
  assert.throws(() => formatMeasurement("en", Infinity, 0));
  assert.throws(() => formatMeasurement("en", 1, 3));
});
test("preview declares a language and direction and labels both controls", () => {
  const html = readFileSync(join(__dirname, "localization.html"), "utf8");
  assert.match(html, /id="preview"[^>]*lang="en"[^>]*dir="ltr"/);
  assert.match(html, /for="locale"/);
  assert.match(html, /for="quantity"/);
});
