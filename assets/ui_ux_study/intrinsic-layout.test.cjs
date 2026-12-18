const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const read = name => fs.readFileSync(path.join(__dirname, name), "utf8");

test("comparison uses identical card content in both layouts", () => {
  const html = read("intrinsic-layout.html");
  const cards = [...html.matchAll(/<article>(.*?)<\/article>/g)].map(m => m[1]);
  assert.equal(cards.length, 10);
  assert.deepEqual(cards.slice(0, 5), cards.slice(5));
  assert.ok(cards.every(card => card.includes('class="card-content"')));
});
test("container query styles a descendant of the size container", () => {
  const css = read("intrinsic-layout.css");
  assert.match(css, /\.cards article\s*\{[^}]*container-type:\s*inline-size/);
  assert.match(css, /@container\s*\(min-width:\s*18rem\)\s*\{\s*\.card-content\s*\{/);
  assert.match(css, /repeat\(auto-fit,\s*minmax/);
  assert.match(css, /flex-wrap:\s*wrap/);
});
