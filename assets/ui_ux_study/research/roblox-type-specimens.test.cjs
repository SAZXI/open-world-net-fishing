const test = require("node:test");
const assert = require("node:assert/strict");
const { samples, labelHeight } = require("./roblox-type-specimens.json");
test("recorded Roblox specimens distinguish wrapped and single-line bounds", () => {
  for (const font of ["Gotham", "GothamMedium", "GothamBold"]) {
    const rows = samples.filter(s => s.font === font);
    assert.equal(rows.length, 3);
    const narrow = rows.find(s => s.width === 160), wide = rows.find(s => s.width === 260);
    assert.ok(narrow.bounds[0] <= narrow.width && narrow.bounds[1] > wide.bounds[1]);
    assert.ok(rows.every(s => s.fits && s.bounds[1] <= labelHeight));
  }
});
