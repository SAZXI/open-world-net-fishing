const test = require("node:test");
const assert = require("node:assert/strict");
const { initial, reduce } = require("./announcement-study.js");
function run(mode, events) {
  return events.reduce((state, type) => reduce(state, { type }), initial(mode));
}
test("grouped progress preserves milestones and completion", () => {
  const state = run("grouped", ["start", "advance", "advance", "advance", "advance"]);
  assert.equal(state.phase, "complete");
  assert.equal(state.percent, 100);
  assert.deepEqual(state.writes.map(w => w.message), [
    "Preparing catch report.", "Catch report 50% complete.", "Catch report ready."
  ]);
});
test("frequent updates expose more writes without changing the outcome", () => {
  const state = run("frequent", ["start", "advance", "advance", "advance", "advance", "advance"]);
  assert.equal(state.percent, 100);
  assert.equal(state.writes.length, 5);
  assert.equal(reduce(state, { type: "advance" }), state);
});
test("interruption clears progress status and gives an actionable alert", () => {
  const state = run("grouped", ["start", "advance", "urgent"]);
  assert.equal(state.phase, "interrupted");
  assert.equal(state.status, "");
  assert.match(state.alert, /Start again/);
  assert.equal(reduce(state, { type: "advance" }), state);
  const restarted = reduce(state, { type: "start" });
  assert.equal(restarted.alert, "");
  assert.equal(restarted.percent, 0);
});
test("reset and mode changes clear prior updates", () => {
  const state = run("grouped", ["start", "start", "reset"]);
  assert.deepEqual(state, initial());
  assert.deepEqual(reduce(state, { type: "mode", value: "frequent" }), initial("frequent"));
  assert.throws(() => initial("unknown"), RangeError);
  assert.throws(() => reduce(state, { type: "unknown" }), RangeError);
});
