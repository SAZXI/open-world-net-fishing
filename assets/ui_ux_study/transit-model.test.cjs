const { test } = require("node:test");
const assert = require("node:assert/strict");
const { evaluate, time } = require("./transit-model.js");
test("live delay invalidates the transfer and cancellation removes the shuttle", () => {
  const data = evaluate();
  assert.equal(data.excluded.find(r => r.id === "express").reason, "Transfer time is too short");
  assert.equal(data.excluded.find(r => r.id === "express").reasonDetail, "1 min available, 5 min required");
  assert.equal(data.excluded.find(r => r.id === "stairs").reason, "Service cancelled");
  assert.deepEqual(data.results.map(r => r.id), ["bus", "direct"]);
});
test("stale data uses schedules and does not assert current cancellation", () => {
  const data = evaluate({ feed: "stale" });
  assert.ok(data.results.some(r => r.id === "express"));
  assert.equal(data.results.find(r => r.id === "express").transferMinutes, 5);
  assert.ok(data.results.some(r => r.id === "stairs"));
  assert.ok(data.results.every(r => r.timing === "schedule only"));
});
test("step-free filter excludes unknown access separately from inaccessible routes", () => {
  const data = evaluate({ stepFree: true, feed: "offline" });
  assert.equal(data.excluded.find(r => r.id === "bus").reason, "Step-free access unconfirmed");
  assert.equal(data.excluded.find(r => r.id === "stairs").reason, "Not step-free");
  assert.ok(data.results.every(r => r.access === "yes"));
});
test("departure, sorting and empty results respect preferences", () => {
  assert.deepEqual(evaluate({ earliest: 560 }).results, []);
  assert.equal(evaluate({ feed: "stale", sort: "transfers" }).results[0].id, "stairs");
  assert.equal(time(565), "09:25");
  assert.throws(() => evaluate({ earliest: NaN }), RangeError);
  assert.throws(() => evaluate({ feed: "unknown" }), RangeError);
});
