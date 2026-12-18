const { test } = require("node:test");
const assert = require("node:assert/strict");
const { initial, reduce, view } = require("./empty-study.js");
function finish(state, outcome, items = []) {
  const pending = reduce(state, { type: "request", outcome });
  return reduce(pending, { type: "response", request: pending.request, items });
}
test("distinguishes loading, empty, failure and denied states", () => {
  const state = initial();
  assert.equal(view(state).kind, "idle");
  assert.equal(view(reduce(state, { type: "request", outcome: "success" })).kind, "loading");
  assert.equal(view(finish(state, "success")).kind, "empty");
  assert.equal(view(finish(state, "error")).action, "retry");
  assert.equal(view(finish(state, "forbidden", ["Secret"])).kind, "forbidden");
  assert.deepEqual(view(finish(state, "forbidden", ["Secret"])).items, []);
});
test("search recovery preserves the collection and clears only the query", () => {
  let state = finish(initial(), "success", ["River trout", "Reef snapper"]);
  state = reduce(state, { type: "query", value: " TROUT " });
  assert.deepEqual(view(state).items, ["River trout"]);
  state = reduce(state, { type: "query", value: "shark" });
  assert.equal(view(state).action, "clear");
  state = reduce(state, { type: "clear" });
  assert.equal(view(state).items.length, 2);
});
test("late responses cannot replace a newer request or restore denied data", () => {
  const first = reduce(initial(), { type: "request", outcome: "success" });
  const second = reduce(first, { type: "request", outcome: "forbidden" });
  const denied = reduce(second, { type: "response", request: second.request, items: [] });
  assert.equal(reduce(denied, { type: "response", request: first.request, items: ["Secret"] }), denied);
  assert.equal(view(denied).kind, "forbidden");
});
test("retry retains the search intent", () => {
  const queried = reduce(initial(), { type: "query", value: "trout" });
  const failed = finish(queried, "error");
  const restored = finish(failed, "success", ["River trout", "Reef snapper"]);
  assert.deepEqual(view(restored).items, ["River trout"]);
});
