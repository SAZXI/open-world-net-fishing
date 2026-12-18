const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { tabDestination } = require("./pattern-model.js");
test("horizontal arrows wrap at both ends", () => {
  assert.equal(tabDestination(2, "ArrowRight", 3), 0);
  assert.equal(tabDestination(0, "ArrowLeft", 3), 2);
  assert.equal(tabDestination(1, "ArrowLeft", 3), 0);
});
test("Home and End move to boundaries; unrelated keys remain available", () => {
  assert.equal(tabDestination(1, "Home", 3), 0);
  assert.equal(tabDestination(1, "End", 3), 2);
  for (const key of ["Tab", "ArrowDown", "Enter", "Escape"]) assert.equal(tabDestination(1, key, 3), null);
});
test("invalid positions are rejected", () => {
  assert.throws(() => tabDestination(0, "Home", 0), RangeError);
  assert.throws(() => tabDestination(3, "Home", 3), RangeError);
});
test("each tab names its matching panel and the panel names its tab", () => {
  const html = fs.readFileSync(path.join(__dirname, "patterns.html"), "utf8");
  for (const name of ["sell", "keep", "showcase"]) {
    assert.match(html, new RegExp(`id="tab-${name}" role="tab"[^>]*aria-controls="panel-${name}"`));
    assert.match(html, new RegExp(`id="panel-${name}" role="tabpanel" aria-labelledby="tab-${name}"`));
  }
  assert.equal((html.match(/aria-selected="true"/g) || []).length, 1);
});
