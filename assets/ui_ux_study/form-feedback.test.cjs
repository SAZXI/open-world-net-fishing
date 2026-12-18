const { test } = require("node:test");
const assert = require("node:assert/strict");
const { validate } = require("./form-feedback.js");
test("waypoint names count grapheme clusters when segmentation is available", { skip: typeof Intl.Segmenter !== "function" }, () => {
  assert.ok(validate({ name: "e\u0301", distance: "1" }).name);
  assert.deepEqual(validate({ name: "e\u0301a", distance: "1" }), {});
  assert.deepEqual(validate({ name: "👩‍🚀a", distance: "1" }), {});
});
test("each invalid field receives a specific correction", () => {
  const errors = validate({ name: " ", distance: "1.5" });
  assert.match(errors.name, /2 to 24/);
  assert.match(errors.distance, /whole distance/);
});
test("valid boundaries pass and nonnumeric values fail", () => {
  for (const distance of ["1", "100"]) assert.deepEqual(validate({ name: "Pier", distance }), {});
  for (const distance of ["", "0", "101", "1e2", "-1"]) assert.ok(validate({ name: "Pier", distance }).distance);
});
