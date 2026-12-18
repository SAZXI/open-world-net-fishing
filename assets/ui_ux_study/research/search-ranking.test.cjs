const { test } = require("node:test");
const assert = require("node:assert/strict");
const { reviewRanking } = require("./search-ranking.cjs");
const grades = { a: 3, b: 1, c: 0, d: 2 };
test("ideal ranking has unit gain and reciprocal rank", () => {
  assert.deepEqual(reviewRanking(grades, ["a", "d", "b"], 3), { ndcg: 1, reciprocalRank: 1 });
});
test("ranking quality depends on order and cutoff", () => {
  const weak = reviewRanking(grades, ["c", "b", "a"], 2);
  assert.equal(weak.reciprocalRank, 0.5);
  assert.ok(weak.ndcg > 0 && weak.ndcg < 1);
  assert.equal(reviewRanking(grades, ["c", "a"], 1).reciprocalRank, 0);
});
test("no relevant judgments and invalid rankings are explicit", () => {
  assert.deepEqual(reviewRanking({ a: 0 }, ["a"]), { ndcg: null, reciprocalRank: null });
  assert.throws(() => reviewRanking(grades, ["a", "a"]), RangeError);
  assert.throws(() => reviewRanking(grades, ["unknown"]), RangeError);
  assert.throws(() => reviewRanking(grades, ["a"], 0), RangeError);
});
