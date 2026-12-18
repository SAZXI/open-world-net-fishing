const test = require("node:test");
const assert = require("node:assert/strict");
const { score, summarize, example } = require("./sus.cjs");

test("alternating item scoring reaches both endpoints and midpoint", () => {
  assert.equal(score([5,1,5,1,5,1,5,1,5,1]).score, 100);
  assert.equal(score([1,5,1,5,1,5,1,5,1,5]).score, 0);
  assert.equal(score(Array(10).fill(3)).score, 50);
});
test("missing responses are not silently imputed", () => {
  const result = score([5,1,5,1,5,1,5,1,5,null]);
  assert.equal(result.score, null);
  assert.deepEqual(result.bounds, [90, 100]);
  const summary = summarize([Array(10).fill(3), Array(10).fill(null)]);
  assert.equal(summary.mean, 50);
  assert.equal(summary.sd, null);
  assert.deepEqual(summary.allParticipantBounds, [25, 75]);
});
test("summaries use complete participant scores and retain missing count", () => {
  const result = summarize(example);
  assert.equal(result.participants, 5);
  assert.equal(result.complete, 3);
  assert.ok(result.sd > 0);
  assert.ok(result.allParticipantBounds[0] <= result.allParticipantBounds[1]);
  assert.equal(summarize([Array(10).fill(null)]).mean, null);
});
test("invalid response shapes and values are rejected", () => {
  for (const items of [[], Array(10), Array(10).fill(0), Array(10).fill(6), Array(10).fill(2.5), Array(10).fill(undefined)]) {
    assert.throws(() => score(items), RangeError);
  }
  assert.throws(() => summarize([]), RangeError);
  assert.throws(() => summarize(Array(1)), RangeError);
});
