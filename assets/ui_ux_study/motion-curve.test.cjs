const test = require('node:test');
const assert = require('node:assert/strict');
const { presets, sample, position } = require('./motion-curve.js');

test('curves share endpoints and linear timing preserves progress', () => {
  for (const curve of Object.values(presets)) {
    assert.equal(sample(0, curve), 0);
    assert.equal(sample(1, curve), 1);
  }
  assert.equal(sample(.37, presets.linear), .37);
});
test('CSS ease solves the time coordinate before evaluating distance', () => {
  assert.ok(Math.abs(sample(.5, presets.ease) - .8024034) < .000001);
  assert.ok(Math.abs(sample(.25, presets['ease-in-out']) + sample(.75, presets['ease-in-out']) - 1) < 1e-9);
  assert.ok(sample(.5, presets.overshoot) > 1);
});
test('retargeting starts at the current position and reduced motion settles immediately', () => {
  const current = position(0, 1, 90, 240, presets['ease-out']);
  assert.equal(position(current, 0, 0, 240, presets['ease-in']), current);
  assert.equal(position(current, 0, 300, 240, presets['ease-in']), 0);
  assert.equal(position(current, 1, 0, 240, presets.ease, true), 1);
});
test('invalid inputs are rejected', () => {
  for (const p of [-1, 2, NaN]) assert.throws(() => sample(p, null), RangeError);
  assert.throws(() => sample(.5, [2, 0, 1, 1]), RangeError);
  assert.throws(() => position(0, 1, 0, 0, null), RangeError);
});
