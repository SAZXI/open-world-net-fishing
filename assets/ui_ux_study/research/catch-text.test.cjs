const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const rows = require("./catch-text-measurements.json");
const source = fs.readFileSync(path.join(__dirname, "../../../src/ReplicatedStorage/Shared/FishConfig.luau"), "utf8");
const ids = [...source.matchAll(/Id = "([^"]+)",\s*DisplayName = "([^"]+)",\s*Rarity = "([^"]+)"/g)].map(m => m[1]);

test("measurements cover every source fish and each selected scenario", () => {
  assert.ok(ids.length > 0);
  for (const id of ids) {
    const cases = rows.filter(row => row.id === id && !row.synthetic);
    assert.equal(cases.length, 6, id);
    assert.equal(new Set(cases.map(row => row.viewport + "/" + row.variant)).size, 6);
  }
  assert.equal(rows.filter(row => row.synthetic).length, 6);
});
test("current reveal uses constrained panels and fixed-size truncated text", () => {
  const vfx = fs.readFileSync(path.join(__dirname, "../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/FishingVfx.luau"), "utf8");
  assert.match(vfx, /panel.Size = UDim2.new\(0.78, 0, 0, if hasMutations then 88 else 68\)/);
  assert.match(vfx, /sizeLimit.MaxSize = Vector2.new\(390, 88\)/);
  assert.match(vfx, /label.TextSize = size/);
  assert.match(vfx, /label.TextTruncate = Enum.TextTruncate.AtEnd/);
  assert.match(vfx, /27, Enum.Font.Garamond, 20/);
});

test("historical measurement snapshot has valid bounds", () => {
  for (const row of rows) {
    assert.ok(Math.abs(row.width - Math.min(390, .72 * row.viewport)) < 1e-8);
    assert.equal(row.height, row.variant === "plain" ? 46 : 62);
    assert.ok(row.largestFit === 0 || (row.largestFit >= 12 && row.largestFit <= 21));
    assert.ok(row.heightAt21 >= row.minHeight);
  }
});
test("comparison sheet is a rendered PNG", () => {
  const png = fs.readFileSync(path.join(__dirname, "catch-text-comparison.png"));
  assert.equal(png.subarray(0, 8).toString("hex"), "89504e470d0a1a0a");
  assert.equal(png.readUInt32BE(16), 1160);
  assert.equal(png.readUInt32BE(20), 850);
});
