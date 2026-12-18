const test = require("node:test");
const assert = require("node:assert/strict");
const { MenuOwnership } = require("./menu-ownership.js");

test("independent shortcuts can leave both modeled menus open", () => {
  const source = new MenuOwnership("source");
  source.key("B"); source.key("T");
  assert.deepEqual(source.visible(), ["Fish Book", "Daily Tasks"]);
  source.key("F");
  assert.equal(source.auto, true);
  source.key("Escape");
  assert.deepEqual(source.visible(), []);
  assert.deepEqual(source.events.slice(-2), ["Close Fish Book", "Close Daily Tasks"]);
});
test("exclusive proposal switches menus and blocks gameplay shortcuts", () => {
  const state = new MenuOwnership("exclusive");
  state.key("B"); state.key("T"); state.key("F");
  assert.deepEqual(state.visible(), ["Daily Tasks"]);
  assert.equal(state.auto, false);
  state.key("Escape"); state.key("F");
  assert.equal(state.auto, true);
});
test("photo hides menus and source shortcuts can still change hidden frames", () => {
  const source = new MenuOwnership("source");
  source.key("B"); source.key("P"); source.key("T");
  assert.deepEqual(source.visible(), ["Photo"]);
  source.key("P");
  assert.deepEqual(source.visible(), ["Fish Book", "Daily Tasks"]);
});
test("exclusive proposal preserves the menu during photo mode", () => {
  const state = new MenuOwnership("exclusive");
  state.key("B"); state.key("P"); state.key("T"); state.key("Escape");
  assert.deepEqual(state.visible(), ["Fish Book"]);
});
test("processed input is ignored except photo exit", () => {
  const state = new MenuOwnership("source");
  state.key("B", true); assert.equal(state.book, false);
  state.key("P"); state.key("Escape", true);
  assert.equal(state.photo, false);
  assert.throws(() => state.key("unknown"));
});
