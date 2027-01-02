const { test } = require("node:test");
const assert = require("node:assert/strict");
const { inspect, readSource } = require("./license-layout.cjs");

test("hidden license pill retains overlapping rank and XP label rectangles", () => {
  assert.match(readSource(), /pillBtn.Visible = false/);
  const result = inspect(readSource());
  assert.deepEqual(result.overlap, { width: 12, height: 18 });
});
test("popover action meets the offset touch target before scaling", () => {
  const result = inspect(readSource());
  assert.equal(result.pill.height, 42);
  assert.equal(result.button.height, 46);
  assert.ok(result.button.height >= 44);
});
test("unknown source syntax requires a new review", () => {
  assert.throws(() => inspect(""), /Cannot locate/);
});
