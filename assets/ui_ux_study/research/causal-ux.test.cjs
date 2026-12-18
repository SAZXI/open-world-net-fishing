const { test } = require('node:test');
const assert = require('node:assert/strict');
const { strata, estimate, collider } = require('./causal-ux.cjs');
const near = (a, b) => assert.ok(Math.abs(a - b) < 1e-9, `${a} != ${b}`);
test('standardization uses the same target mix for both exposures', () => {
  const e = estimate(strata);
  near(e.crude, .46); near(e.adjustedE, .7); near(e.adjustedU, .6); near(e.standardized, .1);
});
test('lack of overlap and invalid target weights are explicit errors', () => {
  assert.throws(() => estimate([{ ...strata[0], exposed: 0, exposedSuccess: 0, weight: 1 }]), /overlap/);
  assert.throws(() => estimate([strata[0]]), /weights/);
});
test('selecting on completion creates an association after random assignment', () => {
  const c = collider();
  near(c.fullDifference, 0); near(c.selectedDifference, -.5);
  assert.equal(c.cells.filter(x => x.c).length, 3);
});
