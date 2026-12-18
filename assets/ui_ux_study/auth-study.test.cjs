const { test } = require("node:test");
const assert = require("node:assert/strict");
const { cases, evaluate } = require("./auth-study.js");

test("each situation has one helpful response and explanatory feedback", () => {
  assert.equal(new Set(cases.map(c => c.id)).size, cases.length);
  for (const item of cases) {
    const results = item.options.map((_, index) => evaluate(item.id, index));
    assert.equal(results.filter(r => r.correct).length, 1);
    assert.ok(results.every(r => r.why.length > 0));
  }
});

test("invalid situations and choices are rejected", () => {
  assert.equal(evaluate("missing", 0), null);
  for (const choice of [-1, 2, "0", NaN]) assert.equal(evaluate("password", choice), null);
});
