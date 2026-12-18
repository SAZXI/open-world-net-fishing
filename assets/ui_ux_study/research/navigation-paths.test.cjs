const { test } = require("node:test");
const assert = require("node:assert/strict");
const { classify, summarize, trees, attempts } = require("./navigation-paths.cjs");
test("correct first choice and direct success are separate measures", () => {
  const result = summarize(trees, attempts);
  assert.deepEqual(result['["A","Invoices"]'],
    { attempts: 3, success: 2, direct: 1, abandoned: 1, correctFirst: 2, backtracks: 2 });
  assert.deepEqual(result['["B","Invoices"]'],
    { attempts: 3, success: 2, direct: 1, abandoned: 0, correctFirst: 3, backtracks: 1 });
});
test("a correct branch followed by a detour is indirect success", () => {
  const result = classify(trees.B, attempts[5]);
  assert.equal(result.success, true);
  assert.equal(result.correctFirst, true);
  assert.equal(result.direct, false);
  assert.equal(result.backtracks, 1);
});
test("invalid jumps, submissions and duplicate attempts are rejected", () => {
  assert.throws(() => classify(trees.A, { ...attempts[0], path: ["/", "Invoices"] }));
  assert.throws(() => classify(trees.A, { ...attempts[0], submitted: "Billing" }));
  assert.throws(() => summarize(trees, [attempts[0], attempts[0]]));
});
