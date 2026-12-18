const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { view, step } = require("./bidi-study.js");
test("locale controls direction and formatted amount without reversing identifiers", () => {
  const en = view("en", 0), ar = view("ar", 0);
  assert.equal(en.dir, "ltr");
  assert.equal(ar.dir, "rtl");
  assert.equal(ar.sku, "RF-12");
  assert.equal(ar.amount, new Intl.NumberFormat("ar").format(1234));
  assert.equal(view("ar", 0, "سمكة A-12").name, "سمكة A-12");
});
test("navigation respects boundaries and preserves logical receipt order", () => {
  assert.equal(step(0, -1), 0);
  assert.equal(step(0, 1), 1);
  assert.equal(step(2, 1), 2);
  assert.equal(view("ar", 0).hasPrevious, false);
  assert.equal(view("en", 2).hasNext, false);
  assert.throws(() => step(-1, 1), RangeError);
  assert.throws(() => view("unknown", 0), RangeError);
});
test("markup isolates names and fixed-direction identifiers", () => {
  const html = fs.readFileSync(path.join(__dirname, "bidi-study.html"), "utf8");
  assert.match(html, /<bdi id="fish-name" dir="auto">/);
  assert.match(html, /<bdi id="sku" dir="ltr">/);
  assert.match(html, /<bdi id="amount" dir="auto">/);
  assert.equal((html.match(/class="bidi-arrow[^"]*" aria-hidden="true"/g) || []).length, 2);
});
