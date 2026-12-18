const { test } = require("node:test");
const assert = require("node:assert/strict");
const { normalize, luminance, contrast, assess } = require("./color-model.js");

test("opaque sRGB colors normalize and invalid inputs are rejected", () => {
  assert.equal(normalize("#AbC"), "aabbcc");
  for (const value of ["red", "#1234", "#xyz", "#12345678", null]) assert.throws(() => normalize(value));
});
test("contrast uses relative luminance and is symmetric", () => {
  assert.equal(luminance("#000"), 0);
  assert.equal(luminance("#fff"), 1);
  assert.equal(contrast("#000", "#fff"), 21);
  assert.equal(contrast("#abc", "#abc"), 1);
  assert.equal(contrast("#123456", "#abcdef"), contrast("#abcdef", "#123456"));
});
test("threshold decisions use unrounded ratios", () => {
  assert.equal(assess("#777", "#fff").normalAA, false);
  assert.equal(assess("#767676", "#fff").normalAA, true);
  assert.equal(assess("#777", "#fff").largeAA, true);
  assert.equal(assess("#000", "#fff").normalAAA, true);
});
