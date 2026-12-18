const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const css = fs.readFileSync(path.join(__dirname, "tokens.css"), "utf8");
const { contrast } = require("./color-model.js");
function color(pattern) {
  const match = css.match(pattern);
  assert.ok(match, "Expected CSS color is present");
  return "#" + match[1];
}
const rootText = color(/--text: #(\w{6});/);
const background = color(/--background: #(\w{6});/);
const surface = color(/--surface: #(\w{6});/);
const accent = color(/--accent: #(\w{6});/);
const border = color(/--border: #(\w{6});/);
const focus = color(/--focus: #(\w{6});/);
const pairs = [
  ["body text", rootText, background, 4.5],
  ["surface text", rootText, surface, 4.5],
  ["accent text", accent, surface, 4.5],
  ["button text", background, accent, 4.5],
  ["surface border", border, surface, 3],
  ["focus against surface", focus, surface, 3],
];
for (const [name, foreground, backgroundColor, minimum] of pairs) {
  test(`${name} meets ${minimum}:1 (${contrast(foreground, backgroundColor).toFixed(2)}:1)`, () => {
    assert.ok(contrast(foreground, backgroundColor) >= minimum);
  });
}
