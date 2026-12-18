const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const read = name => fs.readFileSync(path.join(__dirname, name), "utf8");

test("component reference and market share the secondary button style", () => {
  const shared = read("market.css");
  assert.match(shared, /button\.secondary\s*\{[^}]*background:\s*var\(--surface\)[^}]*color:\s*var\(--text\)[^}]*border-color:\s*var\(--border\)/);
  for (const page of ["components.html", "market-redesign.html"]) {
    assert.match(read(page), /href="market\.css"/);
    assert.match(read(page), /class="secondary"/);
  }
  assert.doesNotMatch(read("components.css"), /button\.secondary\s*\{/);
  assert.doesNotMatch(read("market-redesign.css"), /\.secondary\s*\{/);
  assert.ok(shared.indexOf("button:disabled") > shared.indexOf("button.secondary"));
});
