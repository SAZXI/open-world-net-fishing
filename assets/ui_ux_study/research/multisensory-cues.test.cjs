const { test } = require("node:test");
const assert = require("node:assert/strict");
const { reviewCue, example } = require("./multisensory-cues.cjs");
test("text covers the action when sound is off", () => {
  assert.deepEqual(reviewCue(example.required, example.cues, ["visual-text"], 1000).missing, []);
});
test("a generic sound cannot convey the action", () => {
  assert.deepEqual(reviewCue(example.required, example.cues, ["audio"], 1000).missing, ["haul action"]);
});
test("late narration cannot cover a time-sensitive cue", () => {
  assert.deepEqual(reviewCue(example.required, example.cues, ["audio", "narration"], 200).missing, ["haul action"]);
  assert.deepEqual(reviewCue(example.required, example.cues, ["audio", "narration"], 400).missing, []);
});
test("haptics alone are flagged even when information is declared", () => {
  const result = reviewCue(["net ready"], example.cues, ["haptic"], 1000);
  assert.equal(result.hapticOnly, true);
  assert.deepEqual(result.missing, []);
});
test("invalid timing is rejected", () => {
  assert.throws(() => reviewCue(["ready"], [{ channel: "audio", information: [], atMs: -1 }], ["audio"], 10), RangeError);
});
