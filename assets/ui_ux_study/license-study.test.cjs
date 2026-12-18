const { test } = require("node:test");
const assert = require("node:assert/strict");
const model = require("./license-study-model.js");

test("rebirth requires an open panel and explicit confirmation", () => {
  const initial = model.initial();
  assert.equal(model.update(initial, "confirm"), initial);
  assert.equal(model.update(initial, "request"), initial);
  const open = model.update(initial, "open");
  const request = model.update(open, "request");
  const cancelled = model.update(request, "cancel");
  assert.equal(model.update(cancelled, "confirm").coins, 500);
  assert.equal(model.update(model.update(request, "close"), "confirm").level, 10);
});
test("confirmed practice reset updates the receipt and prevents a repeat", () => {
  const request = model.update(model.update(model.initial(), "open"), "request");
  const done = model.update(request, "confirm");
  assert.equal(done.level, 1);
  assert.equal(done.coins, 0);
  assert.equal(done.rebirths, 1);
  assert.equal(model.eligible(done), false);
  assert.equal(model.update(done, "confirm"), done);
});
test("eligibility requires both thresholds and unknown actions fail", () => {
  const state = model.initial(true);
  assert.equal(model.eligible({ ...state, level: 9 }), false);
  assert.equal(model.eligible({ ...state, catches: 119 }), false);
  assert.equal(model.eligible({ ...state, level: 11 }), true);
  assert.match(state.rank, /International/);
  assert.throws(() => model.update(state, "invalid"), RangeError);
});
