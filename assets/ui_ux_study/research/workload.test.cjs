const { test } = require("node:test");
const assert = require("node:assert/strict");
const { dimensions, rawScore, weightedScore, comparePaired } = require("./workload.cjs");
const ratings = Object.fromEntries(dimensions.map(d => [d, 50]));
function pairs() {
  return dimensions.flatMap((a, i) => dimensions.slice(i + 1)
    .map(b => ({ dimensions: [a, b], choice: a })));
}
test("raw scores require six finite bounded ratings", () => {
  assert.equal(rawScore(ratings), 50);
  for (const value of [NaN, Infinity, -1, 101, "50"])
    assert.throws(() => rawScore({ ...ratings, mental: value }));
  assert.throws(() => rawScore({ mental: 50 }));
});
test("weighted scores count each pair exactly once", () => {
  const result = weightedScore(ratings, pairs());
  assert.equal(result.score, 50);
  assert.deepEqual(Object.values(result.weights), [5, 4, 3, 2, 1, 0]);
  const varied = { ...ratings, mental: 100, frustration: 0 };
  assert.ok(Math.abs(weightedScore(varied, pairs()).score - 1000 / 15) < 1e-10);
  const duplicate = pairs();
  duplicate[1] = duplicate[0];
  assert.throws(() => weightedScore(ratings, duplicate));
  assert.throws(() => weightedScore(ratings, pairs().slice(1)));
});
test("paired comparisons preserve order and missingness", () => {
  const high = Object.fromEntries(dimensions.map(d => [d, 70]));
  const result = comparePaired([
    { participant: "a", order: "AB", A: high, B: ratings },
    { participant: "b", order: "BA", A: ratings, B: high },
    { participant: "c", order: "AB", A: high, B: null },
  ]);
  assert.equal(result.complete, 2);
  assert.equal(result.missingB, 1);
  assert.equal(result.overall.score, 0);
  assert.equal(result.byOrder.AB.score, -20);
  assert.equal(result.byOrder.BA.score, 20);
  assert.equal(comparePaired([]).overall.score, null);
  assert.throws(() => comparePaired([
    { participant: "a", order: "AB", A: high, B: ratings },
    { participant: "a", order: "BA", A: high, B: ratings },
  ]));
});
