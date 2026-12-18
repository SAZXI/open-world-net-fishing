const { test } = require("node:test");
const assert = require("node:assert/strict");
const study = require("./season-study.js");

test("loading and errors never present a default rank as real", () => {
  let s = study.create("gold");
  assert.equal(study.view(s).rank, null);
  s = study.transition(s, { type: "load", result: "failure" });
  assert.equal(study.view(s).rank, null);
  s = study.transition(s, { type: "retry" });
  s = study.transition(s, { type: "load", result: "success" });
  assert.equal(study.view(s).rank.rank, "Gold 4");
  assert.ok(study.view(s).rank.progress < 1);
});
test("unavailable standings stay distinct from an empty board", () => {
  let s = study.transition(study.create(), { type: "load", result: "success" });
  s = study.transition(s, { type: "board", result: "unavailable" });
  assert.match(study.view(s).boardMessage, /unavailable/);
  s = study.transition(s, { type: "board", result: "empty" });
  assert.match(study.view(s).boardMessage, /No ranked catches/);
});
test("recap acknowledgement can fail and be retried", () => {
  let s = study.transition(study.create("platinum"), { type: "load", result: "success" });
  assert.equal(s.recap, "review");
  s = study.transition(s, { type: "ack" });
  s = study.transition(s, { type: "ackResult", result: "failure" });
  assert.equal(s.recap, "error");
  s = study.transition(s, { type: "ack" });
  s = study.transition(s, { type: "ackResult", result: "success" });
  assert.equal(s.recap, "done");
  assert.equal(study.transition(s, { type: "ack" }), s);
});
test("invalid scenarios and unrelated events cannot change state", () => {
  assert.throws(() => study.create("missing"), RangeError);
  const s = study.create();
  assert.equal(study.transition(s, { type: "ackResult", result: "success" }), s);
});
