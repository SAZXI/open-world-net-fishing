const test = require("node:test");
const assert = require("node:assert/strict");
const samples = require("./type-specimens.json");
test("measured specimens cover each font at both available widths", () => {
  for (const family of ["Segoe UI", "Arial", "Georgia"]) {
    const rows = samples.filter(s => s.family === family).sort((a, b) => a.width - b.width);
    assert.deepEqual(rows.map(r => r.width), [160, 260]);
    assert.ok(rows.every(r => r.size === 16 && r.naturalWidth > 160 && r.naturalWidth < 260));
    assert.equal(rows[0].naturalWidth, rows[1].naturalWidth);
    assert.ok(rows[0].wrappedHeight > rows[1].wrappedHeight);
  }
});
