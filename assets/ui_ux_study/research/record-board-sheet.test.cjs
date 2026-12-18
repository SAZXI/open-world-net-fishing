const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { scene, svg } = require("./record-board-sheet.cjs");
test("published diagram and drawing data match the generator", () => {
  assert.equal(fs.readFileSync(path.join(__dirname, "record-board-sheet.svg"), "utf8"), svg());
  assert.deepEqual(JSON.parse(fs.readFileSync(path.join(__dirname, "record-board-sheet.json"), "utf8")), scene());
});
test("diagram shapes remain within the canvas and include both proposals", () => {
  for (const shape of scene()) {
    assert.ok(shape.x >= 0 && shape.y >= 0);
    if (shape.type === "rect") assert.ok(shape.x + shape.w <= 1220 && shape.y + shape.h <= 490);
    else assert.ok(shape.x < 1220 && shape.y + shape.size <= 490);
  }
  assert.ok(scene().some(s => s.value === "Master · 32,000 RP"));
  assert.ok(scene().some(s => s.value === "More rows below ↓"));
});
