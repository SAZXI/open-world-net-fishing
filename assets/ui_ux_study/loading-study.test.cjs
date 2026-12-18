const { test } = require("node:test");
const assert = require("node:assert/strict");
const m = require("./loading-study-model.js");
test("fast results avoid a loading flash, including at the threshold", () => {
  for (const delay of [80, 300]) {
    const done = m.advance(m.start(m.initial(), { collection: "Reef", delay }), 500);
    assert.equal(done.status, "ready");
    assert.equal(done.log.some(line => line.includes("indicator shown")), false);
  }
});
test("slow refresh retains previous data and failure marks it stale", () => {
  const start = m.start(m.initial(), { collection: "Coast", delay: 900, fail: true });
  const waiting = m.advance(start, 400);
  assert.equal(waiting.status, "refreshing-indicator");
  assert.equal(waiting.cache.Coast.value, "12 catches");
  assert.equal(m.advance(waiting, 500).status, "stale-error");
});
test("late responses cannot replace the current selection", () => {
  let s = m.start(m.initial(), { collection: "Coast", delay: 4500 });
  s = m.start(s, { collection: "Reef", delay: 80 });
  s = m.advance(s, 5000);
  assert.equal(s.selected, "Reef");
  assert.equal(s.status, "ready");
  assert.equal(s.cache.Reef.value, "8 catches");
  assert.ok(s.log.some(line => line.includes("Ignored late request 1")));
});
test("failed first load has no stale result and invalid timing is rejected", () => {
  const s = m.advance(m.start(m.initial(), { collection: "Reef", delay: 80, fail: true }), 80);
  assert.equal(s.status, "error");
  assert.equal(s.cache.Reef, undefined);
  assert.throws(() => m.advance(s, -1), RangeError);
  assert.throws(() => m.start(s, { collection: "Unknown", delay: 1 }), RangeError);
});
