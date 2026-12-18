const { test } = require("node:test");
const assert = require("node:assert/strict");
const { lines, create, transition } = require("./story-reading.js");

test("reading advances manually and finishes after the last line", () => {
  let s = create();
  assert.equal(transition(s, { type: "previous" }), s);
  for (let i = 0; i < lines.length; i++) {
    assert.equal(s.index, i);
    s = transition(s, { type: "next" });
  }
  assert.equal(s.phase, "complete");
  assert.equal(transition(s, { type: "next" }), s);
  assert.equal(transition(s, { type: "replay" }).index, 0);
});

test("layout and text size changes preserve reading position", () => {
  let s = transition(create(), { type: "next" });
  s = transition(s, { type: "layout", value: "reading" });
  s = transition(s, { type: "size", value: "larger" });
  assert.deepEqual(s, { index: 1, phase: "reading", layout: "reading", size: "larger" });
  assert.equal(transition(s, { type: "size", value: "invalid" }), s);
});

test("skip can be canceled and replay preserves settings", () => {
  let s = transition(create(), { type: "next" });
  s = transition(s, { type: "skip" });
  assert.equal(transition(s, { type: "next" }), s);
  assert.equal(transition(s, { type: "cancel" }).index, 1);
  s = transition(s, { type: "confirmSkip" });
  assert.equal(s.phase, "skipped");
  assert.equal(transition(s, { type: "replay" }).phase, "reading");
});
