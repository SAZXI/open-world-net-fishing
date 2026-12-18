const test = require("node:test");
const assert = require("node:assert/strict");
const { normalCdf, evaluate, optimalThreshold } = require("./signal-detection.cjs");
const params = { separation: 2, prevalence: 0.1, missCost: 10, falseAlarmCost: 1 };
test("normal probabilities match reference values and symmetry", () => {
  assert.equal(normalCdf(0), 0.5);
  assert.ok(Math.abs(normalCdf(1) - 0.841344746) < 1e-6);
  assert.ok(Math.abs(normalCdf(-2) + normalCdf(2) - 1) < 1e-12);
  assert.equal(normalCdf(Infinity), 1);
});
test("expected event counts sum to volume and threshold trades hits for false alarms", () => {
  const low = evaluate({ ...params, threshold: 0 }), high = evaluate({ ...params, threshold: 2 });
  assert.ok(low.hitRate > high.hitRate && low.falseAlarmRate > high.falseAlarmRate);
  assert.ok(Math.abs(low.hits + low.misses + low.falseAlarms + low.correctRejections - 1000) < 1e-8);
});
test("cost-minimizing threshold beats nearby thresholds under the stated model", () => {
  const threshold = optimalThreshold(params);
  const cost = t => evaluate({ ...params, threshold: t }).cost;
  assert.ok(cost(threshold) < cost(threshold - 0.1));
  assert.ok(cost(threshold) < cost(threshold + 0.1));
  assert.ok(optimalThreshold({ ...params, prevalence: 0.01 }) > threshold);
});
test("invalid assumptions are rejected", () => {
  assert.throws(() => optimalThreshold({ ...params, prevalence: 0 }), RangeError);
  assert.throws(() => evaluate({ ...params, threshold: NaN }), RangeError);
});
test("small miss probabilities remain positive in the upper tail", () => {
  assert.ok(evaluate({ ...params, separation: 10, threshold: 1 }).misses > 0);
});
