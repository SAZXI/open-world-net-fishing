const test = require("node:test");
const assert = require("node:assert/strict");
const { evaluate, example } = require("./recommendation-review.cjs");

test("thresholds trade recall for precision and review workload", () => {
  const costs = { reviewCost: 0.5, missCost: 10 };
  const broad = evaluate(example.broad, costs), strict = evaluate(example.strict, costs);
  assert.equal(broad.total, 200);
  assert.equal(strict.total, 200);
  assert.equal(broad.positive, strict.positive);
  assert.equal(broad.precision, 0.45);
  assert.equal(strict.precision, 0.7);
  assert.equal(broad.recall, 0.9);
  assert.equal(strict.recall, 0.7);
  assert.equal(broad.flagged, 40);
  assert.equal(strict.flagged, 20);
  assert.equal(broad.cost, 40);
  assert.equal(strict.cost, 70);
});

test("undefined rates remain undefined and invalid inputs are rejected", () => {
  const costs = { reviewCost: 1, missCost: 2 };
  const result = evaluate({ tp: 0, fp: 0, fn: 0, tn: 10 }, costs);
  assert.equal(result.precision, null);
  assert.equal(result.recall, null);
  assert.equal(result.falsePositiveRate, 0);
  assert.throws(() => evaluate({ tp: -1, fp: 0, fn: 0, tn: 10 }, costs), RangeError);
  assert.throws(() => evaluate(example.broad, { ...costs, missCost: NaN }), RangeError);
});

test("the preferred cost depends on the cost assumptions", () => {
  const costs = { reviewCost: 5, missCost: 1 };
  assert.ok(evaluate(example.strict, costs).cost < evaluate(example.broad, costs).cost);
});
