const { test } = require("node:test");
const assert = require("node:assert/strict");
const { crude, standardize, example } = require("./stratified-rates.cjs");
test("different group mixes reverse the pooled comparison", () => {
  assert.ok(crude(example.B) > crude(example.A));
  for (const key of ["new", "returning"]) {
    assert.ok(example.B[key].success / example.B[key].total < example.A[key].success / example.A[key].total);
  }
  assert.equal(standardize(example.A, { new: 1, returning: 1 }), 0.6);
  assert.equal(standardize(example.B, { new: 1, returning: 1 }), 0.5);
});
test("weights define the reference population and may exclude a stratum", () => {
  assert.equal(standardize(example.A, { new: 3, returning: 0 }), 0.3);
  assert.equal(crude({}), null);
});
test("missing support, invalid counts and invalid weights are rejected", () => {
  assert.throws(() => standardize(example.A, { missing: 1 }), RangeError);
  assert.throws(() => standardize({ new: { success: 0, total: 0 } }, { new: 1 }), RangeError);
  assert.throws(() => standardize(example.A, { new: -1 }), RangeError);
  assert.throws(() => standardize(example.A, { new: 0 }), RangeError);
  assert.throws(() => crude({ new: { success: 3, total: 2 } }), RangeError);
});
