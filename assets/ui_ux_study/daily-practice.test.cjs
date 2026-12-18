const { test } = require("node:test");
const assert = require("node:assert/strict");
const model = require("./daily-practice.js");
const request = (period, target, generation = 0) => ({ period, target, generation });

test("daily progress and weekly reward availability are distinct", () => {
  const s = model.create();
  assert.deepEqual(model.summary(s.Daily), { completed: 2, ready: 2, bonusReady: false });
  assert.deepEqual(model.summary(s.Weekly), { completed: 3, ready: 4, bonusReady: true });
});
test("claim all affects only the selected period and is repeat safe", () => {
  const s = model.create();
  const result = model.claim(s, request("Weekly", "All"));
  assert.equal(result.count, 4);
  assert.deepEqual(result.state.Daily, s.Daily);
  assert.equal(model.claim(result.state, request("Weekly", "All")).count, 0);
  assert.equal(model.summary(s.Weekly).ready, 4);
});
test("incomplete tasks and bonuses cannot be claimed", () => {
  const s = model.create();
  assert.equal(model.claim(s, request("Daily", "1")).count, 0);
  assert.equal(model.claim(s, request("Daily", "Bonus")).count, 0);
  assert.equal(model.claim(model.complete(s, "Daily"), request("Daily", "Bonus")).count, 1);
});
test("a reset rejects an earlier pending claim and leaves other periods alone", () => {
  const s = model.reset(model.create(), "Daily");
  const result = model.claim(s, request("Daily", "All"));
  assert.equal(result.reason, "Period reset");
  assert.equal(result.count, 0);
  assert.equal(model.summary(s.Weekly).ready, 4);
  assert.equal(model.summary(s.Daily).completed, 0);
  assert.throws(() => model.reset(s, "Monthly"));
});
