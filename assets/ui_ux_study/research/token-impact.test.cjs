const { test } = require("node:test");
const assert = require("node:assert/strict");
const path = require("node:path");
const { analyze, readStudyFiles } = require("./token-impact.cjs");

test("traces aliases and stylesheet imports without looping on cycles", () => {
  const files = {
    "tokens.css": ":root { --brand: #123456; --action: var(--brand); --brand: var(--action); }",
    "button.css": '@import url("tokens.css"); button { color: var(--action); }',
    "page.css": '@import "button.css"; @import "page.css";',
    "index.html": '<link href="page.css" rel="stylesheet">',
    "other.html": '<link rel="stylesheet" href="other.css">',
    "other.css": "/* color: var(--brand) */ p { color: black; }",
  };
  const result = analyze(files, "--brand");
  assert.deepEqual(result.tokens, ["--action", "--brand"]);
  assert.deepEqual(result.styles, ["button.css", "tokens.css"]);
  assert.deepEqual(result.pages, ["index.html"]);
});

test("finds real study consumers of the shared accent", () => {
  const result = analyze(readStudyFiles(path.resolve(__dirname, "..")), "--accent");
  assert.ok(result.styles.includes("market.css"));
  assert.ok(result.pages.includes("components.html"));
  assert.ok(result.pages.includes("market-redesign.html"));
});

test("rejects invalid names and reports unknown tokens without consumers", () => {
  assert.throws(() => analyze({}, "accent"), /custom property/);
  assert.deepEqual(analyze({}, "--unknown"), { tokens: ["--unknown"], styles: [], pages: [] });
});
