const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { review } = require("./markup-review.cjs");

test("finds duplicate IDs, missing references and unnamed controls", () => {
  const issues = review('<p id="a"></p><p id="a"></p><button aria-describedby="missing"></button><input placeholder="Name">');
  assert.ok(issues.includes("Duplicate id: a"));
  assert.ok(issues.some(x => x.includes("references missing missing")));
  assert.ok(issues.includes("Possible unnamed button"));
  assert.ok(issues.includes("Possible unnamed input"));
});
test("recognizes explicit labels, wrapping labels and button text", () => {
  assert.deepEqual(review('<label for="x">Name</label><input id="x"><label>Zone <select></select></label><button>Save</button>'), []);
  assert.deepEqual(review('<script>const x = "<button>"</script><input type="hidden">'), []);
});
test("study pages pass the limited source review", () => {
  const dir = path.resolve(__dirname, "..");
  for (const file of fs.readdirSync(dir).filter(f => f.endsWith(".html"))) {
    assert.deepEqual(review(fs.readFileSync(path.join(dir, file), "utf8")), [], file);
  }
});
