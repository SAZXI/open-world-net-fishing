const { test } = require("node:test");
const assert = require("node:assert/strict");
const { independentFamilyRisk, bonferroni, holm } = require("./multiple-comparisons.cjs");
test("independent all-null risk and endpoints", () => {
  assert.ok(Math.abs(independentFamilyRisk(0.05, 5) - (1 - 0.95 ** 5)) < 1e-12);
  assert.equal(independentFamilyRisk(0, 5), 0);
  assert.equal(independentFamilyRisk(1, 5), 1);
});
test("adjustments preserve original order and Holm monotonicity", () => {
  const p = [0.04, 0.012, 0.2, 0.007, 0.03];
  const h = holm(p), b = bonferroni(p);
  [0.09, 0.048, 0.2, 0.035, 0.09].forEach((v, i) => assert.ok(Math.abs(h[i] - v) < 1e-12));
  assert.ok(h.every((v, i) => v >= p[i] && v <= b[i] + 1e-12));
  assert.deepEqual(holm([0, 1]), [0, 1]);
});
test("invalid values are rejected", () => {
  assert.throws(() => holm([]), RangeError);
  assert.throws(() => bonferroni([NaN]), RangeError);
  assert.throws(() => independentFamilyRisk(0.05, 0), RangeError);
});
