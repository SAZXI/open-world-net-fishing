const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { row, sheet } = require("./fish-row-sheet.cjs");

test("sheet is reproducible and includes the four states and compact example", () => {
  assert.equal(fs.readFileSync(path.join(__dirname, "fish-row-sheet.svg"), "utf8"), sheet());
  for (const name of ["Default", "Selected", "Focus", "Unavailable", "Compact arrangement"]) assert.ok(sheet().includes(name));
});
test("labels are escaped and selected and focus treatments are distinct", () => {
  const base = { x: 0, y: 0, width: 300, name: "Fish & <Perch>" };
  assert.match(row(base), /Fish &amp; &lt;Perch>/);
  assert.ok(row({ ...base, state: "selected" }).includes("stroke-linejoin"));
  assert.ok(row({ ...base, state: "focus" }).includes('stroke="#ffe08a"'));
  const combined = row({ ...base, state: "selected-focus" });
  assert.ok(combined.includes('stroke="#ffe08a"') && combined.includes("stroke-linejoin"));
  assert.throws(() => row({ ...base, width: 100 }), RangeError);
  assert.throws(() => row({ ...base, state: "missing" }), RangeError);
});
test("compact row preserves a multiline name and metadata", () => {
  const result = row({ x: 0, y: 0, width: 300, compact: true, name: "Northern Harbor|Perch" });
  assert.ok(result.includes("Northern Harbor"));
  assert.ok(result.includes("Perch"));
  assert.ok(result.includes("1.3 kg"));
});
