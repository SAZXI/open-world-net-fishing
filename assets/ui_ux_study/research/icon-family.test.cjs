const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { icons, drawing, standalone, sheet } = require("./icon-family.cjs");

test("standalone vectors and comparison sheet match their generator", () => {
  for (const name of Object.keys(icons)) {
    for (const small of [false, true]) {
      const file = path.join(__dirname, "icon-family", name + (small ? "-small" : "") + ".svg");
      const svg = fs.readFileSync(file, "utf8");
      assert.equal(svg, standalone(name, small));
      assert.match(svg, /viewBox="0 0 24 24"/);
      assert.doesNotMatch(svg, /(?:href=|<script)/i);
    }
  }
  assert.equal(fs.readFileSync(path.join(__dirname, "icon-family.svg"), "utf8"), sheet());
  assert.throws(() => drawing("missing"), RangeError);
});

test("rendered comparison is a PNG at the intended resolution", () => {
  const png = fs.readFileSync(path.join(__dirname, "icon-family.png"));
  assert.equal(png.subarray(0, 8).toString("hex"), "89504e470d0a1a0a");
  assert.equal(png.readUInt32BE(16), 1460);
  assert.equal(png.readUInt32BE(20), 1500);
});
