const test = require("node:test");
const assert = require("node:assert/strict");
const { entries, filter } = require("./collection-model.js");
test("default view contains every species in alphabetical order", () => {
  const all = filter(entries);
  assert.equal(all.length, entries.length);
  assert.deepEqual(all.map(x => x.name), [...all].sort((a,b) => a.name.localeCompare(b.name,"en")).map(x => x.name));
});
test("search ignores case and surrounding whitespace", () => {
  assert.deepEqual(filter(entries, { query: "  SILVER " }).map(x => x.name), ["Silver Mackerel", "Silver Minnow"]);
});
test("filters combine and preserve the source collection", () => {
  const original = JSON.stringify(entries);
  const matches = filter(entries, { zone: "Sunny Island", rarity: "Common", status: "Undiscovered" });
  assert.deepEqual(matches.map(x => x.name), ["Cove Goby"]);
  assert.equal(JSON.stringify(entries), original);
});
test("no matches and discovery filters are explicit", () => {
  assert.equal(filter(entries, { query: "no such fish" }).length, 0);
  assert.ok(filter(entries, { status: "Discovered" }).every(x => x.discovered));
  assert.ok(filter(entries, { status: "Undiscovered" }).every(x => !x.discovered));
});
test("search supports accent folding", () => {
  const sample = [{ name: "Café Fish", zone: "Test", rarity: "Common", discovered: true }];
  assert.equal(filter(sample, { query: "cafe" }).length, 1);
});
