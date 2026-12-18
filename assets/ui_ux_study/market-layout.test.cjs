const { test } = require("node:test");
const assert = require("node:assert/strict");
const { scaleFor, overlap, estimate } = require("./market-layout.cjs");
test("viewport scale follows the source clamp", () => {
  assert.equal(scaleFor(1020, 600), 1);
  assert.equal(scaleFor(500, 300), 0.55);
  assert.equal(scaleFor(666, 374), 374 / 600);
});
test("header rectangles overlap while footer actions are separate", () => {
  const { sizes, titleTabOverlap } = estimate(1020, 600);
  assert.deepEqual(titleTabOverlap, [12, 24]);
  assert.deepEqual(overlap(sizes.selected, sizes.all), [0, 38]);
  assert.deepEqual(overlap(sizes.list, sizes.selected), [192, 0]);
});
test("compact estimates shrink targets below the project touch reference", () => {
  const { sizes } = estimate(666, 374);
  assert.ok(sizes.sellOne[2] < 44 && sizes.sellOne[3] < 44);
  assert.ok(sizes.close[2] < 44 && sizes.close[3] < 44);
});
