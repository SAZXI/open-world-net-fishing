const { test } = require("node:test");
const assert = require("node:assert/strict");
const { reviewFunnel } = require("./funnel.cjs");
const trace = (attempt, terminal = "success") =>
  ["start", "select", "submit", terminal].map((kind, seq) => ({ attempt, seq, kind }));

test("arrival order and exact retransmissions do not change counts", () => {
  const events = trace("a");
  const result = reviewFunnel(["a"], [...events].reverse().concat(events[3]));
  assert.deepEqual(result.counts, { start: 1, select: 1, submit: 1, success: 1 });
  assert.equal(result.duplicates, 1);
});
test("failures and missing observations stay in the enrollment denominator", () => {
  const result = reviewFunnel(["a", "b", "c"], [...trace("a", "failure"), ...trace("b").slice(0, 2)]);
  assert.equal(result.enrolled, 3);
  assert.deepEqual(result.counts, { start: 2, select: 2, submit: 1, success: 0 });
  assert.equal(result.failures, 1);
  assert.equal(result.incomplete, 2);
});
test("conflicts, skipped steps and events after a terminal state are quarantined", () => {
  const result = reviewFunnel(["a", "b", "c"], [
    ...trace("a"), { attempt: "a", seq: 3, kind: "failure" },
    { attempt: "b", seq: 0, kind: "start" }, { attempt: "b", seq: 2, kind: "submit" },
    ...trace("c"), { attempt: "c", seq: 4, kind: "start" }
  ]);
  assert.equal(result.quarantined, 3);
  assert.equal(result.counts.success, 0);
});
test("rejects unknown fields, unknown tokens and invalid enrollment", () => {
  const result = reviewFunnel(["a"], [
    { attempt: "a", seq: 0, kind: "start", playerName: "example" },
    { attempt: "b", seq: 0, kind: "start" },
    { attempt: "a", seq: NaN, kind: "start" }
  ]);
  assert.equal(result.rejected, 3);
  assert.throws(() => reviewFunnel(["a", "a"], []));
  assert.equal(reviewFunnel([], []).enrolled, 0);
});
