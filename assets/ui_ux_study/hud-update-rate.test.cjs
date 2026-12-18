const test = require('node:test');
const assert = require('node:assert/strict');
const { simulate, atTime } = require('./hud-update-rate.js');

test('per-frame display has no sampled lag', () => {
  for (const hz of [30, 60, 120]) {
    const result = simulate({ renderHz: hz, updateHz: hz });
    assert.ok(result.maxLag < 1e-9);
    assert.equal(result.frames.at(-1).shown, 1);
  }
});
test('lower rates hold the previous sample and finish at the endpoint', () => {
  const result = simulate({ renderHz: 60, updateHz: 15 });
  const frame = atTime(result, .05);
  assert.ok(frame.shown < frame.actual);
  assert.ok(result.maxLag <= 1 / 15 + 1e-9);
  assert.ok(Math.abs(result.maxDistance - result.maxLag / 1.4 * 240) < 1e-9);
  assert.equal(result.frames.at(-1).shown, 1);
  assert.ok(result.updates < simulate({ renderHz: 60, updateHz: 60 }).updates);
});
test('width scales distance without changing lag', () => {
  const a = simulate({ width: 240 }), b = simulate({ width: 150 });
  assert.equal(a.maxLag, b.maxLag);
  assert.ok(Math.abs(b.maxDistance / a.maxDistance - 150 / 240) < 1e-9);
});
test('reject invalid settings', () => {
  for (const options of [{ renderHz: 0 }, { updateHz: 120 }, { duration: NaN }, { width: -1 }]) {
    assert.throws(() => simulate(options), RangeError);
  }
  assert.throws(() => atTime(simulate(), NaN), RangeError);
});
