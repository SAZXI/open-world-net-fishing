const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { sheet } = require("./perception-sheet.cjs");
test("published perception sheet matches its generator", () => {
  assert.equal(fs.readFileSync(path.join(__dirname, "perception-sheet.svg"), "utf8"), sheet());
});
test("sheet includes all six perception cues", () => {
  for (const cue of ["Proximity", "Similarity", "Common region", "Continuity", "Closure", "Figure and ground"]) {
    assert.ok(sheet().includes(`>${cue}</text>`));
  }
});
