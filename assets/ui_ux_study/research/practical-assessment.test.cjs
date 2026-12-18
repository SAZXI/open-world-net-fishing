const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { tasks, levels, nextSteps } = require("./practical-assessment.cjs");

test("practical tasks specify artifacts and reference existing guide sections", () => {
  const guide = fs.readFileSync(path.resolve(__dirname, "../../../myrobloxgame/docs/06_References/UI and UX Design Learning Guide.md"), "utf8");
  assert.ok(tasks.length >= 4);
  for (const task of tasks) {
    assert.ok(guide.split(/\r?\n/).includes("## " + task.section), task.section);
    assert.ok(task.deliverable && task.review && task.criteria.length >= 3);
  }
});
test("self-review yields criterion-specific next steps without a mastery score", () => {
  const result = nextSteps(tasks[0], [0, 1, 3]);
  assert.equal(result[0].evidence, levels[0]);
  assert.match(result[1].next, /Build or document/);
  assert.match(result[2].next, /Record limits/);
  assert.throws(() => nextSteps(tasks[0], [0, 1]));
  assert.throws(() => nextSteps(tasks[0], [0, 1, 4]));
});
