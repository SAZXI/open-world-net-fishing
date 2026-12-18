const { test } = require("node:test");
const assert = require("node:assert/strict");
const { summarize, example } = require("./icon-study.cjs");

test("recognition and finding have separate denominators and confusion counts", () => {
  const groups = summarize(example);
  assert.equal(groups.length, 4);
  assert.deepEqual(groups.map(g => g.rate), [1/3, 2/3, 2/3, 1]);
  assert.equal(groups[0].responses.book, 1);
  assert.equal(groups[1].responses.none, 1);
});
test("empty data produces no rates and invalid coding is rejected", () => {
  assert.deepEqual(summarize([]), []);
  assert.throws(() => summarize([{ variant: "A", icon: "sell", task: "finding", response: "unknown" }]), TypeError);
});
