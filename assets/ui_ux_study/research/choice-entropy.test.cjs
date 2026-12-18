const { test } = require("node:test");
const assert = require("node:assert/strict");
const { entropy, reviewGrouping } = require("./choice-entropy.cjs");
const near = (a, b) => assert.ok(Math.abs(a - b) < 1e-10);
test("equal and certain choices have expected information", () => {
  near(entropy([1, 1, 1, 1]), 2);
  near(entropy([0, 5, 0]), 0);
});
test("grouping preserves total choice information", () => {
  const r = reviewGrouping([40, 30, 20, 10], [[0, 1], [2, 3]]);
  near(r.flat, r.combined);
  near(r.flat, 1.8464393446710154);
  near(reviewGrouping([1, 0], [[0], [1]]).combined, 0);
});
test("invalid weights and non-partitions are rejected", () => {
  assert.throws(() => entropy([0, 0]), RangeError);
  assert.throws(() => entropy([1, -1]), RangeError);
  assert.throws(() => reviewGrouping([1, 1], [[0], [0]]), RangeError);
  assert.throws(() => reviewGrouping([1, 1], [[0]]), RangeError);
});
