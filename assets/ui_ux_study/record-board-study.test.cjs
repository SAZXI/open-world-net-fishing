const test = require("node:test");
const assert = require("node:assert/strict");
const model = require("./record-board-study.js");
function request(state, tab) {
  return model.reduce(state, { type: "request", tab });
}
function response(state, tab, outcome, requestId = state.panels[tab].request) {
  return model.reduce(state, { type: "response", tab, outcome, request: requestId });
}
test("initial loading, empty and failure have distinct messages", () => {
  let state = request(model.initial(), "Mine");
  assert.match(model.message(state.panels.Mine), /Loading/);
  state = response(state, "Mine", "empty");
  assert.deepEqual(state.panels.Mine.rows, []);
  assert.match(model.message(state.panels.Mine), /No records/);
  state = response(request(state, "Server"), "Server", "error");
  assert.match(model.message(state.panels.Server), /could not be loaded/);
});
test("refresh retains previous results and reports failure", () => {
  let state = response(request(model.initial(), "Season"), "Season", "success");
  const rows = state.panels.Season.rows;
  state = request(state, "Season");
  assert.match(model.message(state.panels.Season), /previous results/);
  state = response(state, "Season", "error");
  assert.equal(state.panels.Season.rows, rows);
  assert.match(model.message(state.panels.Season), /Refresh failed/);
});
test("late responses cannot overwrite a newer request or change the selected tab", () => {
  let state = request(model.initial(), "Mine");
  const first = state.panels.Mine.request;
  state = request(state, "Mine");
  state = model.reduce(state, { type: "tab", tab: "Season" });
  assert.equal(response(state, "Mine", "error", first), state);
  state = response(state, "Mine", "success");
  assert.equal(state.tab, "Season");
  assert.equal(state.panels.Mine.phase, "ready");
});
test("thresholds remain individually available and invalid events fail", () => {
  assert.equal(model.thresholds.length, 5);
  assert.deepEqual(model.thresholds.at(-1), ["Master", 32000]);
  assert.throws(() => model.reduce(model.initial(), { type: "tab", tab: "Other" }), RangeError);
  assert.throws(() => response(request(model.initial(), "Mine"), "Mine", "unknown"), RangeError);
});
test("tab keys follow orientation and preserve normal scrolling keys", () => {
  assert.equal(model.tabDestination(0, "ArrowLeft", "horizontal"), 2);
  assert.equal(model.tabDestination(2, "ArrowDown", "vertical"), 0);
  assert.equal(model.tabDestination(1, "ArrowDown", "horizontal"), null);
  assert.equal(model.tabDestination(1, "ArrowRight", "vertical"), null);
  assert.equal(model.tabDestination(1, "Home", "vertical"), 0);
  assert.equal(model.tabDestination(1, "End", "horizontal"), 2);
  assert.throws(() => model.tabDestination(3, "Home", "horizontal"), RangeError);
});
