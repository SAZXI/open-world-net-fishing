const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const dir = path.resolve(__dirname, "../../../myrobloxgame/docs/06_References");
test("curriculum assigns every guide section exactly once", () => {
  const guide = fs.readFileSync(path.join(dir, "UI and UX Design Learning Guide.md"), "utf8");
  const curriculum = fs.readFileSync(path.join(dir, "UI UX Study Curriculum.md"), "utf8");
  const headings = [...guide.matchAll(/^## (\d+)\. /gm)].map(m => Number(m[1]));
  const assigned = [...curriculum.matchAll(/^Sections · (.+)$/gm)].flatMap(m => m[1].trim().split(/,\s*/).map(Number));
  assert.equal(new Set(assigned).size, assigned.length);
  assert.deepEqual(assigned.sort((a, b) => a - b), headings.sort((a, b) => a - b));
});
