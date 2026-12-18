const { test } = require('node:test');
const assert = require('node:assert/strict');
const { difficulty, effectiveWidth, analyze } = require('./pointing-study.cjs');

test('effective width uses sample endpoint spread and preserves bias', () => {
  const result = effectiveWidth([1, 2, 3]);
  assert.equal(result.meanOffset, 2);
  assert.equal(result.width, 4.133);
  assert.equal(effectiveWidth([5, 5]).width, 0);
  for (const offsets of [[], [1], [1, NaN], [1, Infinity]]) {
    assert.throws(() => effectiveWidth(offsets), RangeError);
  }
});
test('Shannon difficulty uses consistent units and handles zero distance', () => {
  assert.equal(difficulty(240, 24), Math.log2(11));
  assert.equal(difficulty(0, 24), 0);
  assert.equal(difficulty(24, 2.4), difficulty(240, 24));
});
test('fit recovers a known line and retains misses', () => {
  const result = analyze([1, 3, 7].map(distance => ({ distance, width: 1,
    trials: [{ ms: 100 + 50 * difficulty(distance, 1), hit: false }] })));
  assert.equal(result.intercept, 100);
  assert.equal(result.slope, 50);
  assert.equal(result.rows[0].misses, 1);
});
test('invalid measurements and constant difficulty are rejected', () => {
  for (const args of [[-1, 1], [1, 0], [Infinity, 1], [1, NaN]]) assert.throws(() => difficulty(...args), RangeError);
  const row = { distance: 1, width: 1, trials: [{ ms: 100, hit: true }] };
  assert.throws(() => analyze([row, row]), RangeError);
  assert.throws(() => analyze([row, { ...row, trials: [{ ms: 0, hit: true }] }]), RangeError);
});
