const { test } = require("node:test");
const assert = require("node:assert/strict");
const { destination } = require("./spatial-focus.js");
const box = (id, x, y, extra = {}) => ({
  id, left: x, right: x + 40, top: y, bottom: y + 30, ...extra,
});

test("directions follow rows and columns without wrapping", () => {
  const items = [box("a", 0, 0), box("b", 50, 0), box("c", 0, 40), box("d", 50, 40)];
  assert.equal(destination(items, "a", "ArrowRight"), "b");
  assert.equal(destination(items, "a", "ArrowDown"), "c");
  assert.equal(destination(items, "d", "ArrowUp"), "b");
  assert.equal(destination(items, "d", "ArrowRight"), null);
  assert.equal(destination(items, "a", "toString"), null);
});

test("disabled and hidden controls are skipped", () => {
  const items = [box("a", 0, 0), box("b", 50, 0, { disabled: true }),
    box("c", 100, 0, { hidden: true }), box("d", 150, 0)];
  assert.equal(destination(items, "a", "ArrowRight"), "d");
});

test("alignment takes priority and changing geometry changes the route", () => {
  assert.equal(destination([box("a", 0, 0), box("b", 45, 35), box("c", 150, 0)], "a", "ArrowRight"), "c");
  const compact = [box("a", 0, 0), box("b", 0, 40), box("c", 0, 80)];
  assert.equal(destination(compact, "a", "ArrowDown"), "b");
  assert.equal(destination(compact, "a", "ArrowRight"), null);
});
