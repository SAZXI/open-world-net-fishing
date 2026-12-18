const { test } = require("node:test");
const assert = require("node:assert/strict");
const { estimate } = require("./resource-budget.cjs");
const input = { sessions: 10, assetBytes: 1000, cacheHitRate: 0.5, updatesPerSession: 2, bytesPerUpdate: 50 };
test("separates uncached assets from update traffic", () => {
  assert.deepEqual(estimate(input), { assets: 5000, updates: 1000, total: 6000 });
  assert.equal(estimate({ ...input, cacheHitRate: 1 }).assets, 0);
});
test("rejects invalid assumptions", () => {
  assert.throws(() => estimate({ ...input, cacheHitRate: 1.1 }));
  assert.throws(() => estimate({ ...input, sessions: -1 }));
  assert.throws(() => estimate({ ...input, bytesPerUpdate: NaN }));
});
