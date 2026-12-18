"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { scene, svg, WIDTH, HEIGHT } = require("./world-status-sheet.cjs");

test("published drawing matches the scene", () => {
  assert.equal(fs.readFileSync(path.join(__dirname,"world-status-sheet.svg"),"utf8"), svg());
  assert.deepEqual(JSON.parse(fs.readFileSync(path.join(__dirname,"world-status-sheet.json"),"utf8")), scene());
});
test("drawing elements stay inside the sheet", () => {
  for (const s of scene()) {
    assert.ok(s.x >= 0 && s.y >= 0);
    if (s.type === "rect") assert.ok(s.x+s.w <= WIDTH && s.y+s.h <= HEIGHT);
    else assert.ok(s.x < WIDTH && s.y+s.size <= HEIGHT);
  }
});
test("proposed controls have the intended height", () => {
  const controls = scene().filter(s=>s.type === "rect" && s.fill === "#102432");
  assert.equal(controls.length, 6);
  assert.ok(controls.slice(0,2).every(s=>s.h === 22.38));
  assert.ok(controls.slice(2).every(s=>s.h >= 44));
});
