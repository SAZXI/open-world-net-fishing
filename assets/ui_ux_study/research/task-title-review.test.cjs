const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const data = require("./task-title-measurements.json");
const { review } = require("./task-title-review.cjs");
test("measurement snapshot covers the current task titles", () => {
  const root = path.resolve(__dirname, "../../..");
  const titles = ["DailyTasksConfig.luau", "WeeklyTasksConfig.luau"].flatMap(file => {
    const source = fs.readFileSync(path.join(root, "src/ReplicatedStorage/Shared", file), "utf8");
    return [...source.matchAll(/Title = "([^"]+)"/g)].map(m => m[1]);
  });
  assert.deepEqual([...new Set(titles)].sort(), data.rows.map(r => r.title).sort());
});
test("all measured combinations contain finite bounds", () => {
  for (const row of data.rows) {
    assert.equal(row.measurements.length, 6);
    for (const m of row.measurements) {
      assert.ok([16, 18, 20].includes(m.size) && [420, 240].includes(m.width));
      assert.ok(Number.isFinite(m.x) && m.x > 0 && Number.isFinite(m.y) && m.y >= m.size);
    }
  }
});
test("narrow text wraps and changes the scrolling decision", () => {
  const wide = review(666, 374, 20), narrow = review(320, 240, 20);
  assert.equal(wide.textWidth, 420);
  assert.equal(wide.tallest[0].height, 20);
  assert.equal(narrow.textWidth, 240);
  assert.equal(narrow.tallest[0].height, 40);
  assert.equal(narrow.scrollPanel, true);
  assert.equal(review(500, 400, 20).supported, false);
});
