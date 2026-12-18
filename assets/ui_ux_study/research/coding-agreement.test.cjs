const test = require("node:test");
const assert = require("node:assert/strict");
const { agreement, exercise } = require("./coding-agreement.cjs");

test("agreement accounts for marginal label frequencies", () => {
  const result = agreement([true, true, false, false], [true, false, true, false]);
  assert.equal(result.observed, 0.5);
  assert.equal(result.expected, 0.5);
  assert.equal(result.kappa, 0);
});
test("perfect agreement and undefined constant-label case", () => {
  assert.equal(agreement([true, false], [true, false]).kappa, 1);
  assert.equal(agreement([false, false], [false, false]).kappa, null);
});
test("systematic disagreement can produce negative kappa", () => {
  assert.equal(agreement([true, false], [false, true]).kappa, -1);
});
test("invalid inputs are rejected", () => {
  assert.throws(() => agreement([], []));
  assert.throws(() => agreement([true], [true, false]));
  assert.throws(() => agreement([1], [true]));
});
test("exercise identifies specific disagreements", () => {
  assert.equal(agreement(...exercise.price).firstOnly, 1);
  assert.equal(exercise.ids.filter((_, i) => exercise.filters[0][i] !== exercise.filters[1][i])[0], "O6");
  assert.equal(agreement(...exercise.recovery).kappa, 1);
});
