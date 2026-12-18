const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
test("task panel concept is a rendered PNG at the intended board size", () => {
  const png = fs.readFileSync(path.join(__dirname, "task-panel-study.png"));
  assert.equal(png.subarray(0, 8).toString("hex"), "89504e470d0a1a0a");
  assert.equal(png.readUInt32BE(16), 1560);
  assert.equal(png.readUInt32BE(20), 880);
  assert.ok(png.length > 1000);
});
