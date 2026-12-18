const test = require("node:test");
const assert = require("node:assert/strict");
const { assess, forecasts } = require("./calibration-review.cjs");
const close = (a, b) => assert.ok(Math.abs(a - b) < 1e-10, a + " != " + b);

test("same ranking can have different probability errors", () => {
  const measured = assess(forecasts.measured, 5);
  const confident = assess(forecasts.confident, 5);
  const baseline = assess(forecasts.baseline, 5);
  close(measured.brier, 0.16);
  close(measured.ece, 0);
  close(confident.brier, 0.1825);
  close(confident.ece, 0.15);
  close(baseline.brier, 0.25);
  close(baseline.ece, 0);
});

test("endpoints and invalid inputs are handled", () => {
  const result = assess([{ probability: 0, outcome: 0 }, { probability: 1, outcome: 1 }], 2);
  assert.deepEqual(result.groups.map(g => g.index), [0, 1]);
  assert.equal(result.brier, 0);
  assert.throws(() => assess([]), RangeError);
  assert.throws(() => assess([{ probability: 1.1, outcome: 1 }]), RangeError);
  assert.throws(() => assess([{ probability: 0.5, outcome: true }]), RangeError);
  assert.throws(() => assess(forecasts.measured, 0), RangeError);
});
