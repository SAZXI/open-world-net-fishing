const { test } = require("node:test");
const assert = require("node:assert/strict");
const { create, transition } = require("./booking-model.js");
const act = (state, type, extra = {}) => transition(state, { type, ...extra });
const pending = () => act(act(act(create(), "select", { id: "a" }), "review"), "submit");

test("review requires an available selection and change preserves it", () => {
  const initial = create();
  assert.equal(act(initial, "review"), initial);
  assert.equal(act(initial, "select", { id: "missing" }), initial);
  const review = act(act(initial, "select", { id: "b" }), "review");
  const changed = act(review, "change");
  assert.equal(changed.screen, "choose");
  assert.equal(changed.selected, "b");
  assert.equal(act(changed, "clear").selected, null);
});
test("pending ignores duplicate submit and stale responses", () => {
  const s = pending();
  assert.equal(act(s, "submit"), s);
  assert.equal(act(s, "resolve", { id: 9, mode: "ok" }), s);
  assert.equal(act(s, "resolve", { id: s.request.id, mode: "invalid" }), s);
});
test("unavailable slot is removed and another can be selected", () => {
  const s = pending();
  const next = act(s, "resolve", { id: s.request.id, mode: "unavailable" });
  assert.equal(next.screen, "choose");
  assert.equal(next.selected, null);
  assert.ok(!next.available.includes("a"));
  assert.equal(act(next, "select", { id: "a" }), next);
  assert.equal(act(next, "select", { id: "b" }).selected, "b");
});
test("unknown result requires a status check before management", () => {
  const s = pending();
  const unknown = act(s, "resolve", { id: s.request.id, mode: "unknown" });
  assert.equal(unknown.screen, "unknown");
  assert.equal(act(unknown, "submit"), unknown);
  assert.equal(act(unknown, "cancelReview"), unknown);
  const confirmed = act(unknown, "check");
  assert.equal(confirmed.screen, "confirmed");
  assert.equal(confirmed.booking.reference, "BK-1");
});
test("cancellation requires review and can be abandoned", () => {
  const s = pending();
  const confirmed = act(s, "resolve", { id: s.request.id, mode: "ok" });
  assert.equal(act(confirmed, "cancel"), confirmed);
  const review = act(confirmed, "cancelReview");
  assert.equal(act(review, "keep").screen, "confirmed");
  const canceled = act(review, "cancel");
  assert.equal(canceled.booking, null);
  assert.equal(act(canceled, "restart").screen, "choose");
});
