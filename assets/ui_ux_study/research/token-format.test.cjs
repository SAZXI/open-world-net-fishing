const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { compile } = require("./token-format.cjs");
const example = require("./design-tokens.example.json");

test("typed example translates roles to CSS references and baseline values", () => {
  const css = compile(example);
  const baseline = fs.readFileSync(path.join(__dirname, "../tokens.css"), "utf8");
  assert.match(css, /--role-background: var\(--palette-page\)/);
  assert.match(css, /--role-text: var\(--palette-text\)/);
  assert.match(css, /--space-small: 8px/);
  for (const [palette, role] of [["page", "background"], ["text", "text"], ["accent", "accent"]]) {
    const value = css.match(new RegExp(`--palette-${palette}: (#[\\da-f]{6})`))[1];
    assert.ok(baseline.includes(`--${role}: ${value};`));
  }
});
test("rejects circular, missing and mismatched references", () => {
  assert.throws(() => compile({ a: { $value: "{b}" }, b: { $value: "{a}" } }), /Circular/);
  assert.throws(() => compile({ a: { $value: "{missing}" } }), /Missing/);
  assert.throws(() => compile({ a: { $type: "dimension", $value: "{b}" }, b: { $type: "color", $value: example.palette.page.$value } }), /Type mismatch/);
});
test("rejects unsupported values and colliding output names", () => {
  assert.throws(() => compile({ a: { $value: "red" } }), /Unsupported/);
  assert.throws(() => compile({ a: { $type: "dimension", $value: { value: 2, unit: "em" } } }), /Unsupported/);
  const token = { $type: "dimension", $value: { value: 1, unit: "px" } };
  assert.throws(() => compile({ "a-b": token, a: { b: token } }), /duplicate/);
  assert.throws(() => compile({ a: { $extends: "{b}" } }), /outside/);
});
test("an untyped alias takes its target type before its group default", () => {
  const css = compile({ dimensions: { $type: "dimension", small: { $value: { value: 8, unit: "px" } } },
    colors: { $type: "color", alias: { $value: "{dimensions.small}" } } });
  assert.match(css, /--colors-alias: var\(--dimensions-small\)/);
});
