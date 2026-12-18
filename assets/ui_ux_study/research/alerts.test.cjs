const { test } = require("node:test");
const assert = require("node:assert/strict");
const { reviewAlerts, examples } = require("./alerts.cjs");

test("alert rates use the appropriate denominators", () => {
  const r = reviewAlerts(examples.sensitive);
  assert.equal(r.precision, 1 / 3);
  assert.equal(r.recall, 0.9);
  assert.equal(r.specificity, 0.8);
});
test("preferred threshold depends on the cost of a miss", () => {
  const cost = (name, missCost) => reviewAlerts(examples[name], { missCost }).cost;
  assert.ok(cost("selective", 5) < cost("sensitive", 5));
  assert.ok(cost("selective", 10) > cost("sensitive", 10));
});
test("undefined rates and invalid inputs are explicit", () => {
  assert.equal(reviewAlerts({ tp: 0, fp: 0, fn: 0, tn: 0 }).precision, null);
  assert.throws(() => reviewAlerts({ tp: -1, fp: 0, fn: 0, tn: 0 }), RangeError);
  assert.throws(() => reviewAlerts(examples.sensitive, { missCost: NaN }), RangeError);
});
