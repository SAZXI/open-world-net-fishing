const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { sheet } = require("./layout-sheet.cjs");
const { layout } = require("../market-reflow.cjs");

test("published sheet matches its generator", () => {
  assert.equal(fs.readFileSync(path.join(__dirname, "layout-sheet.svg"), "utf8"), sheet());
});
test("sheet includes all viewport and panel dimensions", () => {
  for (const [width, height] of [[1020, 600], [666, 374], [320, 240]]) {
    const { panel } = layout({ width, height });
    assert.ok(sheet().includes(`${width} × ${height}`));
    assert.ok(sheet().includes(`Panel ${panel.width} × ${panel.height}`));
  }
  assert.ok(sheet().includes("· scrolls"));
});
