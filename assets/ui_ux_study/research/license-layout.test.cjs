const { test } = require("node:test");
const assert = require("node:assert/strict");
const { inspect, readSource } = require("./license-layout.cjs");

test("current source reveals overlapping rank and XP label rectangles", () => {
  const result = inspect(readSource());
  assert.deepEqual(result.overlap, { width: 12, height: 18 });
});
test("current source button heights fall below the workspace touch target", () => {
  const result = inspect(readSource());
  assert.equal(result.pill.height, 42);
  assert.equal(result.button.height, 28);
  assert.ok(result.pill.height < 44 && result.button.height < 44);
});
test("unknown source syntax requires a new review", () => {
  assert.throws(() => inspect(""), /Cannot locate/);
});
