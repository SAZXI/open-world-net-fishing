const { test } = require("node:test");
const assert = require("node:assert/strict");
const data = require("./navigation-data.json");
const { cooccurrence, treeResults } = require("./navigation.cjs");

test("card pairs count participants once and reject incomplete sorts", () => {
  const pairs = cooccurrence(data);
  assert.equal(pairs.length, 15);
  const pair = pairs.find(p => p.pair[0] === "Team members" && p.pair[1] === "Access roles");
  assert.equal(pair.together, 4);
  assert.equal(pair.total, 4);
  const invalid = structuredClone(data);
  invalid.sorts[0].groups[0].pop();
  assert.throws(() => cooccurrence(invalid));
});
test("tree outcomes separate first branch and final destination", () => {
  const result = treeResults(data);
  assert.deepEqual(result.A.invoice, { attempts: 3, correctFinal: 2, correctFirst: 1, noFinal: 1 });
  assert.deepEqual(result.B.roles, { attempts: 3, correctFinal: 1, correctFirst: 2, noFinal: 1 });
});
test("duplicate and unknown tree attempts are rejected", () => {
  for (const mutate of [
    s => s.attempts.push(s.attempts[0]),
    s => { s.attempts[0].first = "Unknown"; },
    s => { s.attempts[0].final = "Unknown"; },
  ]) {
    const copy = structuredClone(data);
    mutate(copy);
    assert.throws(() => treeResults(copy));
  }
});
