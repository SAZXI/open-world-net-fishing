const { test } = require("node:test");
const assert = require("node:assert/strict");
const { sampleRatioMismatch, successBounds, effectBounds } = require("./experiment-quality.cjs");

test("exact assignment diagnostic handles balanced and sparse counts", () => {
  assert.equal(sampleRatioMismatch(60, 60).p, 1);
  assert.ok(Math.abs(sampleRatioMismatch(0, 4).p - 0.125) < 1e-12);
  assert.equal(sampleRatioMismatch(80, 40).p, sampleRatioMismatch(40, 80).p);
  assert.ok(sampleRatioMismatch(80, 40).p < 0.001);
  assert.throws(() => sampleRatioMismatch(0, 0), RangeError);
});
test("missing outcomes produce bounds over all assigned participants", () => {
  assert.deepEqual(successBounds({ assigned: 10, observed: 8, success: 6 }),
    { missing: 2, lower: 0.6, upper: 0.8 });
  const result = effectBounds({ assigned: 10, observed: 8, success: 6 },
    { assigned: 10, observed: 9, success: 7 });
  assert.ok(Math.abs(result.lower - -0.1) < 1e-12);
  assert.ok(Math.abs(result.upper - 0.2) < 1e-12);
  assert.throws(() => successBounds({ assigned: 5, observed: 6, success: 1 }), RangeError);
});

test("the worked decision remains uncertain despite higher observed success", () => {
  const a = { assigned: 100, observed: 95, success: 65 };
  const b = { assigned: 100, observed: 75, success: 60 };
  const bounds = effectBounds(a, b);
  assert.ok(b.success / b.observed > a.success / a.observed);
  assert.ok(Math.abs(bounds.lower + 0.1) < 1e-12);
  assert.ok(Math.abs(bounds.upper - 0.2) < 1e-12);
  assert.equal(sampleRatioMismatch(a.assigned, b.assigned).p, 1);
});
