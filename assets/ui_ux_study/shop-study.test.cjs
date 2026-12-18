const { test } = require("node:test");
const assert = require("node:assert/strict");
const m = require("./shop-study-model.js");
const act = (s, type, extra = {}) => m.update(s, { type, ...extra });
test("unaffordable purchases preserve balance and explain the block", () => {
  const s = act(m.initial(), "buy");
  assert.equal(s.phase, "idle");
  assert.equal(s.server.coins, 9000);
  assert.match(s.message, /Not enough/);
});
test("lost response requires reconciliation and cannot spend twice", () => {
  let s = act(act(m.initial(), "earn"), "buy");
  assert.equal(s.phase, "pending");
  assert.equal(act(s, "buy"), s);
  s = act(s, "deliver", { outcome: "lost" });
  assert.equal(s.phase, "unknown");
  assert.equal(s.server.coins, 500);
  assert.equal(s.view.coins, 13000);
  assert.deepEqual(s.view.owned, []);
  assert.equal(act(s, "buy"), s);
  s = act(s, "check");
  assert.equal(s.phase, "idle");
  assert.deepEqual(s.server.owned, ["coral"]);
  assert.deepEqual(s.view.owned, ["coral"]);
});
test("platform cancellation does not grant ownership or spend game coins", () => {
  let s = act(act(m.initial(), "select", { item: "gold" }), "buy");
  assert.equal(s.phase, "prompt");
  s = act(s, "prompt-cancel");
  assert.deepEqual(s.server.owned, []);
  assert.equal(s.server.coins, 9000);
  s = act(act(s, "buy"), "prompt-complete");
  assert.equal(s.phase, "unknown");
  s = act(s, "check");
  assert.deepEqual(s.server.owned, ["gold"]);
});
test("rejection preserves the selection and balance", () => {
  const s = act(act(act(m.initial(), "earn"), "buy"), "deliver", { outcome: "reject" });
  assert.equal(s.item, "coral");
  assert.equal(s.server.coins, 13000);
  assert.equal(s.phase, "idle");
});
