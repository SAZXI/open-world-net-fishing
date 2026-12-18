const test = require("node:test");
const assert = require("node:assert/strict");
const { wilson, summarize, difference, synthetic } = require("./ux-metrics.cjs");
test("Wilson interval matches the symmetric midpoint example", () => {
  const r = wilson(50, 100);
  assert.ok(Math.abs(r.lower - 0.4038) < 0.0001);
  assert.ok(Math.abs(r.upper - 0.5962) < 0.0001);
});
test("boundary intervals stay within probability limits", () => {
  assert.equal(wilson(0, 10).lower, 0);
  assert.equal(wilson(10, 10).upper, 1);
  assert.ok(wilson(0, 10).upper > 0);
  assert.ok(wilson(10, 10).lower < 1);
});
test("invalid counts are rejected", () => {
  for (const [x, n] of [[0, 0], [-1, 2], [3, 2], [0.5, 2], [1, NaN]]) {
    assert.throws(() => wilson(x, n), RangeError);
  }
});
test("synthetic groups use participant denominators", () => {
  assert.equal(summarize(synthetic.A).success.rate, 40 / 60);
  assert.equal(summarize(synthetic.B).errors.rate, 9 / 60);
});
test("independent difference includes zero for the example", () => {
  const d = difference(synthetic.A, synthetic.B);
  assert.ok(Math.abs(d.estimate - 0.15) < 1e-10);
  assert.ok(d.lower < 0 && d.upper > 0.30);
  assert.throws(() => difference({ success: 2, total: 3 }, synthetic.B), RangeError);
});
