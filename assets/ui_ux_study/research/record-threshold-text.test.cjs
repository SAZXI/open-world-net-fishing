const test = require("node:test");
const assert = require("node:assert/strict");
const data = require("./record-threshold-text-measurements.json");
test("recorded wrapping needs depend on wording and available height", () => {
  const original = data.samples.filter(s => s.text === "original");
  const expanded = data.samples.filter(s => s.text === "expanded");
  assert.ok(original.find(s => s.height === 38).fits);
  assert.equal(original.find(s => s.height === 20).fits, false);
  assert.equal(expanded.find(s => s.height === 38).fits, false);
  assert.ok(expanded.find(s => s.height === 100).bounds[1] > 38);
});
