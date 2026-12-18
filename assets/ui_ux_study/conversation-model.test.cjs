const { test } = require("node:test");
const assert = require("node:assert/strict");
const { create, transition, choices } = require("./conversation-model.js");
const input = (state, value, fail = false) => transition(state, { type: "input", value, fail });

test("visible replies match each step and remain available after failure", () => {
  let state = create();
  for (const [expected, reply] of [
    [["Monday", "Tuesday", "Repeat", "Cancel"], "Monday"],
    [["Morning", "Afternoon", "Repeat", "Cancel"], "Morning"],
    [["Yes", "No", "Repeat", "Cancel"], "Yes"],
  ]) {
    assert.deepEqual(choices(state), expected);
    if (state.step === "confirm") assert.deepEqual(choices(input(state, reply, true)), expected);
    state = input(state, reply);
  }
  assert.deepEqual(choices(state), []);
  assert.deepEqual(choices(input(create(), "Cancel")), []);
});

test("booking requires explicit confirmation", () => {
  let state = input(create(), "Monday");
  state = input(state, "morning");
  assert.equal(state.step, "confirm");
  assert.match(state.message, /Monday.*morning/);
  state = input(state, "yes");
  assert.equal(state.step, "done");
  assert.equal(input(state, "yes"), state);
});
test("rejection, cancellation and retry preserve the intended state", () => {
  let state = input(input(create(), "Tuesday"), "afternoon");
  const failed = input(state, "yes", true);
  assert.equal(failed.step, "confirm");
  assert.equal(failed.day, "Tuesday");
  assert.equal(input(failed, "yes").step, "done");
  state = input(state, "no");
  assert.equal(state.step, "day");
  assert.equal(state.day, null);
  assert.equal(input(state, "cancel").step, "canceled");
});
test("repeated no-match and no-input events end gracefully", () => {
  let state = input(create(), "Friday");
  assert.equal(state.step, "day");
  assert.equal(state.misses, 1);
  state = transition(state, { type: "silence" });
  state = input(state, "unknown");
  assert.equal(state.step, "canceled");
  assert.match(state.message, /restart/);
  assert.equal(transition(state, { type: "reset" }).step, "day");
});
test("repeat and valid replies reset the error count", () => {
  let state = input(create(), "unknown");
  state = input(state, "repeat");
  assert.equal(state.misses, 0);
  state = input(state, "  MONDAY ");
  assert.equal(state.step, "time");
  assert.equal(state.misses, 0);
});
