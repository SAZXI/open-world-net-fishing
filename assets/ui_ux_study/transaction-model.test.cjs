const { test } = require("node:test");
const assert = require("node:assert/strict");
const { create, transition, createServer, sell, message } = require("./transaction-model.js");
const act = (state, type, extra = {}) => transition(state, { type, ...extra });
const start = () => act(create(), "begin", { ids: ["minnow"] });

test("lost response can be reconciled without another sale", () => {
  const uncertain = act(start(), "deliver", { mode: "response_lost" });
  assert.equal(uncertain.phase, "uncertain");
  assert.match(message(uncertain), /couldn’t confirm/);
  const checked = act(uncertain, "check");
  assert.equal(checked.phase, "confirmed");
  assert.equal(checked.server.coins, 620);
  assert.equal(checked.receipt.amount, 120);
});

test("retry after a lost response reuses the key and cannot credit twice", () => {
  const uncertain = act(start(), "deliver", { mode: "response_lost" });
  const pending = act(uncertain, "retry");
  assert.deepEqual(pending.request, uncertain.request);
  const confirmed = act(pending, "deliver", { mode: "success" });
  assert.equal(confirmed.server.coins, 620);
  assert.equal(Object.keys(confirmed.server.receipts).length, 1);
});

test("lost request can be checked and retried", () => {
  const uncertain = act(start(), "deliver", { mode: "request_lost" });
  const checked = act(uncertain, "check");
  assert.equal(checked.phase, "not_found");
  assert.equal(checked.server.coins, 500);
  const confirmed = act(act(checked, "retry"), "deliver", { mode: "success" });
  assert.equal(confirmed.server.coins, 620);
});

test("keys bind to the same item set and invalid requests do not mutate the server", () => {
  const server = createServer();
  const result = sell(server, "key", ["ray", "minnow"]);
  assert.deepEqual(sell(result.server, "key", ["minnow", "ray"]).receipt, result.receipt);
  assert.throws(() => sell(result.server, "key", ["ray"]), /another sale/);
  assert.throws(() => sell(server, "other", ["minnow", "minnow"]), /Invalid/);
  assert.throws(() => sell(server, "other", ["missing"]), /unavailable/);
  assert.equal(server.coins, 500);
});

test("pending and uncertain requests cannot be replaced", () => {
  const pending = start();
  const uncertain = act(pending, "deliver", { mode: "response_lost" });
  assert.equal(act(pending, "begin", { ids: ["ray"] }), pending);
  assert.equal(act(uncertain, "begin", { ids: ["ray"] }), uncertain);
  assert.equal(act(uncertain, "reset").phase, "ready");
});

test("definitive rejection allows editing without changing inventory", () => {
  const rejected = act(start(), "deliver", { mode: "too_far" });
  assert.equal(rejected.phase, "rejected");
  assert.equal(rejected.server.coins, 500);
  assert.deepEqual(rejected.request.ids, ["minnow"]);
  assert.match(message(rejected), /Move closer/);
  const ready = act(rejected, "continue");
  const next = act(ready, "begin", { ids: ["minnow"] });
  assert.notEqual(next.request.key, rejected.request.key);
  assert.equal(act(next, "deliver", { mode: "success" }).server.coins, 620);
});
test("only settled outcomes permit returning to selection", () => {
  const pending = start();
  const uncertain = act(pending, "deliver", { mode: "response_lost" });
  assert.equal(act(pending, "continue"), pending);
  assert.equal(act(uncertain, "continue"), uncertain);
  const confirmed = act(uncertain, "check");
  const ready = act(confirmed, "continue");
  assert.equal(ready.phase, "ready");
  assert.equal(ready.server.fish.some(f => f.id === "minnow"), false);
  assert.equal(act(ready, "begin", { ids: ["minnow"] }), ready);
});

test("a delayed original can arrive after a not-found check and before retry", () => {
  const delayed = act(start(), "deliver", { mode: "request_delayed" });
  const missing = act(delayed, "check");
  assert.equal(missing.phase, "not_found");
  assert.match(message(missing), /may still arrive/);
  const late = act(missing, "deliver_late");
  assert.equal(late.phase, "not_found");
  assert.equal(late.server.coins, 620);
  const confirmed = act(act(late, "retry"), "deliver", { mode: "success" });
  assert.equal(confirmed.phase, "confirmed");
  assert.equal(confirmed.server.coins, 620);
  assert.equal(Object.keys(confirmed.server.receipts).length, 1);
});
test("a retry can commit before the original arrives", () => {
  const delayed = act(start(), "deliver", { mode: "request_delayed" });
  const confirmed = act(act(delayed, "retry"), "deliver", { mode: "success" });
  const late = act(confirmed, "deliver_late");
  assert.equal(late.server.coins, 620);
  assert.deepEqual(late.receipt, confirmed.receipt);
});
test("a terminal rejection fences a delayed original", () => {
  const delayed = act(start(), "deliver", { mode: "request_delayed" });
  const rejected = act(act(delayed, "retry"), "deliver", { mode: "too_far" });
  const late = act(rejected, "deliver_late");
  assert.equal(late.phase, "rejected");
  assert.equal(late.server.coins, 500);
  assert.equal(late.delayed.length, 0);
});
test("a committed sale is not reported rejected when a retry is now too far away", () => {
  const uncertain = act(start(), "deliver", { mode: "response_lost" });
  const confirmed = act(act(uncertain, "retry"), "deliver", { mode: "too_far" });
  assert.equal(confirmed.phase, "confirmed");
  assert.equal(confirmed.server.coins, 620);
});
