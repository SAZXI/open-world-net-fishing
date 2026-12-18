const test = require("node:test");
const assert = require("node:assert/strict");
const { summarizeTime, example } = require("./task-time.cjs");

test("success-only timing can favor the design with fewer successes", () => {
  const a = summarizeTime(example.A, 30), b = summarizeTime(example.B, 30);
  assert.equal(a.successfulMedian, 13);
  assert.equal(b.successfulMedian, 7);
  assert.deepEqual(a.successBounds, [4/6, 4/6]);
  assert.deepEqual(b.successBounds, [2/6, 3/6]);
  assert.ok(a.cappedTimeBounds[1] < b.cappedTimeBounds[0]);
});
test("early censoring leaves the horizon outcome unknown", () => {
  const r = summarizeTime([{outcome:"censored",time:4}], 10);
  assert.deepEqual(r.successBounds, [0, 1]);
  assert.deepEqual(r.cappedTimeBounds, [4, 10]);
  assert.equal(r.successfulMedian, null);
});
test("terminal failure and abandonment do not count as fast successes", () => {
  const r = summarizeTime([{outcome:"failure",time:1},{outcome:"abandoned",time:2}], 10);
  assert.deepEqual(r.cappedTimeBounds, [10, 10]);
  assert.deepEqual(r.successBounds, [0, 0]);
});
test("events after the horizon and censoring at the horizon are known non-successes", () => {
  const r = summarizeTime([{outcome:"success",time:11},{outcome:"censored",time:10}], 10);
  assert.equal(r.unknown, 0);
  assert.deepEqual(r.cappedTimeBounds, [10, 10]);
});
test("invalid observations are rejected", () => {
  assert.throws(() => summarizeTime([], 10), RangeError);
  assert.throws(() => summarizeTime([{outcome:"success",time:-1}], 10), RangeError);
  assert.throws(() => summarizeTime([{outcome:"other",time:1}], 10), RangeError);
  assert.throws(() => summarizeTime(example.A, Infinity), RangeError);
});
