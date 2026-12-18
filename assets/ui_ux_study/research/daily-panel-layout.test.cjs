const { test } = require("node:test");
const assert = require("node:assert/strict");
const { estimate } = require("./daily-panel-layout.cjs");
test("unscaled compact viewport clips the centered panel and left edge of the pill", () => {
  const result = estimate(666, 374, false);
  assert.equal(result.panel.y, -19);
  assert.equal(result.pill.x, 212);
  assert.equal(result.clipped, true);
});
test("uniform scaling estimate preserves the panel but reduces target height", () => {
  const result = estimate(666, 374, true);
  assert.equal(result.scale, 374 / 600);
  assert.equal(result.clipped, false);
  assert.ok(result.claim.height < 19);
  assert.ok(result.close.width < 18);
});
test("scale floor can still leave a panel clipped", () => {
  assert.equal(estimate(300, 200, true).scale, 0.55);
  assert.equal(estimate(300, 200, true).clipped, true);
  assert.throws(() => estimate(0, 100, true), RangeError);
});
