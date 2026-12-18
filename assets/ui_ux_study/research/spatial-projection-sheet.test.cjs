"use strict";
const {test}=require("node:test");
const assert=require("node:assert/strict");
const fs=require("node:fs"), path=require("node:path");
const sheet=require("./spatial-projection-sheet.cjs");
test("published spatial sheet matches its source",()=>{
  assert.equal(fs.readFileSync(path.join(__dirname,"spatial-projection-sheet.svg"),"utf8"),sheet.svg());
  assert.deepEqual(JSON.parse(fs.readFileSync(path.join(__dirname,"spatial-projection-sheet.json"),"utf8")),sheet.scene());
});
test("diagram geometry stays inside the canvas",()=>{
  for (const s of sheet.scene()) {
    assert.ok(s.x>=0 && s.y>=0);
    if (s.type==="rect") assert.ok(s.x+s.w<=sheet.width && s.y+s.h<=sheet.height);
    else if (s.type==="line") assert.ok(s.x2>=0 && s.x2<=sheet.width && s.y2>=0 && s.y2<=sheet.height);
    else assert.ok(s.x<sheet.width && s.y+s.size<=sheet.height);
  }
});
