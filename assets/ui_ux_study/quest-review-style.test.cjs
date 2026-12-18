const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { contrast } = require("./color-model.js");
const read = name => fs.readFileSync(path.join(__dirname, name), "utf8");

test("quest text and action colors meet selected contrast thresholds", () => {
  const css = read("quest-review.css");
  const roles = Object.fromEntries([...css.matchAll(/(--quest-[\w-]+):\s*(#[\da-f]{6});/gi)].map(m => [m[1], m[2]]));
  for (const [foreground, background, minimum] of [
    ["--quest-text", "--quest-panel", 4.5],
    ["--quest-muted", "--quest-surface", 4.5],
    ["--quest-accent", "--quest-panel", 4.5],
  ]) assert.ok(contrast(roles[foreground], roles[background]) >= minimum, foreground);
});

test("compact layout allows actions to stack", () => {
  assert.match(read("quest-review.css"), /@media\s*\(max-width:\s*420px\)[\s\S]*?\.quest-actions button\s*\{\s*flex:\s*1 1 100%/);
});

test("hidden content stays hidden despite shared grid styling", () => {
  assert.match(read("quest-review.css"), /\.quest-panel \[hidden\]\s*\{\s*display:\s*none\s*!important/);
});
