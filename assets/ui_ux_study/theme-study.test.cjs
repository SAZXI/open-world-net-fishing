const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { audit } = require("./theme-study.js");
const read = name => fs.readFileSync(path.join(__dirname, name), "utf8");
function colorsInBlock(css, selector) {
  const start = css.indexOf(selector + " {");
  assert.notEqual(start, -1, "Missing " + selector);
  const block = css.slice(start, css.indexOf("}", start));
  return Object.fromEntries([...block.matchAll(/(--[\w-]+):\s*(#[\da-f]{6});/gi)].map(m => [m[1], m[2]]));
}
const dark = colorsInBlock(read("tokens.css"), ":root");
const css = read("theme-study.css");
const light = { ...dark, ...colorsInBlock(css, ':root[data-theme="light"]') };

test("both baseline themes satisfy the selected color-pair thresholds", () => {
  for (const tokens of [dark, light]) {
    const results = audit(tokens);
    assert.equal(results.length, 6);
    assert.deepEqual(results.filter(r => !r.passes).map(r => r.label), []);
  }
});

test("accent changes affect both button labels and links", () => {
  for (const [name, tokens] of [["dark", dark], ["light", light]]) {
    const changed = { ...tokens, ...colorsInBlock(css, ':root[data-theme="' + name + '"][data-change="preview"]') };
    const failed = audit(changed).filter(r => !r.passes).map(r => r.label);
    assert.deepEqual(failed, ["Primary label on fill", "Link on surface"]);
  }
});

test("invalid or missing colors are rejected", () => {
  assert.throws(() => audit({ ...dark, "--accent": "transparent" }), RangeError);
  assert.throws(() => audit({}), RangeError);
});
