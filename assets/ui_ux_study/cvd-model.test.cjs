const { test } = require("node:test");
const assert = require("node:assert/strict");
const { simulate } = require("./cvd-model.js");
test("original colors normalize and invalid types are rejected", () => {
  assert.equal(simulate("#AbC"), "#aabbcc");
  assert.throws(() => simulate("#fff", "unknown"), RangeError);
  assert.throws(() => simulate("red", "protan"), RangeError);
});
test("published linear RGB matrices preserve black and near-neutral white", () => {
  for (const type of ["protan", "deutan", "tritan"]) {
    assert.equal(simulate("#000", type), "#000000");
    assert.equal(simulate("#fff", type), "#ffffff");
  }
});
test("simulation transforms and clips saturated colors", () => {
  assert.equal(simulate("#f00", "protan"), "#6d5f00");
  assert.notEqual(simulate("#f00", "deutan"), simulate("#0f0", "deutan"));
});
