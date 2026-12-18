"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const { focusArea } = require("./focus-area.cjs");

test("insetting a thin outline reduces its area", () => {
  assert.deepEqual(focusArea(90, 30, 2, 3), { reference: 480, indicator: 416 });
  assert.deepEqual(focusArea(90, 30, 3, 3), { reference: 480, indicator: 612 });
});
test("thickness cannot produce negative inner dimensions", () => {
  assert.equal(focusArea(10, 10, 100).indicator, 100);
  assert.equal(focusArea(10, 10, 2, 20).indicator, 0);
});
test("invalid dimensions are rejected", () => {
  for (const args of [[0, 10, 2], [10, 10, -1], [10, Infinity, 2], [10, 10, 2, NaN]]) {
    assert.throws(() => focusArea(...args), RangeError);
  }
});
