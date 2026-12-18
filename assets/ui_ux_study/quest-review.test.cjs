const { test } = require("node:test");
const assert = require("node:assert/strict");
const quest = require("./quest-review.js");

test("preview prefers ordinary low-value matches and confirmation consumes once", () => {
  const state = quest.create(), review = quest.preview(state);
  assert.deepEqual(review.fish.map(f => f.id), ["p1", "p2", "p3"]);
  assert.equal(review.retainedMutated, 1);
  const result = quest.confirm(state, review.revision);
  assert.equal(result.status, "success");
  assert.deepEqual(result.state.bag.map(f => f.id), ["p4"]);
  assert.equal(result.coins, 3250);
  assert.equal(quest.confirm(result.state, review.revision).status, "complete");
  assert.equal(state.bag.length, 4);
});
test("changed inventory requires a new review, including when a mutated fish is needed", () => {
  const state = quest.create(), old = quest.preview(state), changed = quest.removeFish(state);
  assert.equal(quest.confirm(changed, old.revision).status, "stale");
  const next = quest.preview(changed);
  assert.equal(next.status, "ready");
  assert.ok(next.fish.some(f => f.mutated));
  const insufficient = quest.removeFish(changed);
  assert.equal(quest.preview(insufficient).status, "missing");
  assert.equal(quest.confirm(insufficient, insufficient.revision).status, "missing");
});
