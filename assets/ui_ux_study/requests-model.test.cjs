const { test } = require("node:test");
const assert = require("node:assert/strict");
const model = require("./requests-model.js");
const act = (state, action) => model.transition(state, action);

test("sorting preserves selection and orders priority by rank", () => {
  let state = act(model.create(), { type: "select", id: "R101", checked: true });
  state = act(state, { type: "sort", key: "priority" });
  assert.equal(model.visible(state)[0].priority, "Low");
  state = act(state, { type: "sort", key: "priority" });
  assert.equal(model.visible(state)[0].priority, "High");
  assert.deepEqual(state.selected, ["R101"]);
});
test("filter clears selection and select visible excludes resolved rows", () => {
  let state = act(model.create(), { type: "selectVisible", checked: true });
  assert.equal(state.selected.length, 4);
  state = act(state, { type: "filter", value: "Resolved" });
  assert.deepEqual(state.selected, []);
  assert.equal(model.visible(state).length, 2);
  state = act(state, { type: "selectVisible", checked: true });
  assert.deepEqual(state.selected, []);
});
test("resolve and undo restore only the last batch", () => {
  let state = act(model.create(), { type: "select", id: "R101", checked: true });
  state = act(state, { type: "resolve" });
  assert.equal(state.rows.find(r => r.id === "R101").status, "Resolved");
  state = act(state, { type: "select", id: "R102", checked: true });
  state = act(state, { type: "resolve" });
  state = act(state, { type: "undo" });
  assert.equal(state.rows.find(r => r.id === "R101").status, "Resolved");
  assert.equal(state.rows.find(r => r.id === "R102").status, "Open");
  assert.equal(state.rows.find(r => r.id === "R103").status, "Resolved");
  assert.deepEqual(state.undoIds, []);
});
test("invalid and ineligible selections cannot change requests", () => {
  const state = model.create();
  assert.equal(act(state, { type: "select", id: "R103", checked: true }), state);
  assert.equal(act(state, { type: "select", id: "missing", checked: true }), state);
  assert.equal(act(state, { type: "resolve" }), state);
});
