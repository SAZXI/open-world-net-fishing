const { test } = require("node:test");
const assert = require("node:assert/strict");
const { reviewTargets } = require("./target-spacing.cjs");
const rect = (id, x, y, width, height) => ({ id, x, y, width, height });

test("24 pixel targets meet the size threshold", () => {
  assert.deepEqual(reviewTargets([rect("a", 0, 0, 24, 24)]),
    [{ id: "a", sizeMet: true, spacingConflicts: [] }]);
});
test("20 pixel targets need a four pixel gap in a horizontal row", () => {
  const pair = gap => reviewTargets([rect("a", 0, 0, 20, 20), rect("b", 20 + gap, 0, 20, 20)]);
  assert.deepEqual(pair(0)[0].spacingConflicts, ["b"]);
  assert.deepEqual(pair(4)[0].spacingConflicts, []);
});
test("spacing circle must also clear the actual neighboring target", () => {
  const result = reviewTargets([rect("a", 0, 0, 10, 10), rect("large", 16, -10, 30, 30)]);
  assert.deepEqual(result[0].spacingConflicts, ["large"]);
  assert.equal(result[1].sizeMet, true);
});
test("diagonal spacing uses Euclidean distance", () => {
  const result = reviewTargets([rect("a", 0, 0, 10, 10), rect("b", 19, 19, 10, 10)]);
  assert.deepEqual(result[0].spacingConflicts, []);
});

test("W3C examples distinguish a single row from closely stacked rows", () => {
  const row = [rect("a", 0, 0, 44, 16), rect("b", 44, 0, 44, 16)];
  assert.deepEqual(reviewTargets(row).map(r => r.spacingConflicts), [[], []]);
  const stacked = [...row, rect("c", 0, 17, 44, 16)];
  assert.ok(reviewTargets(stacked)[0].spacingConflicts.includes("c"));
});

test("a small target needs clearance from a large target as well as other circles", () => {
  const touching = reviewTargets([rect("small", 0, 0, 16, 16), rect("large", 16, -4, 100, 24)]);
  const spaced = reviewTargets([rect("small", 0, 0, 16, 16), rect("large", 20, -4, 100, 24)]);
  assert.deepEqual(touching[0].spacingConflicts, ["large"]);
  assert.deepEqual(spaced[0].spacingConflicts, []);
});
test("reject invalid or duplicate targets", () => {
  assert.throws(() => reviewTargets([rect("a", 0, 0, 0, 10)]), RangeError);
  assert.throws(() => reviewTargets([rect("a", 0, 0, 10, 10), rect("a", 20, 0, 10, 10)]), RangeError);
  assert.throws(() => reviewTargets([rect("a", NaN, 0, 10, 10)]), RangeError);
});
