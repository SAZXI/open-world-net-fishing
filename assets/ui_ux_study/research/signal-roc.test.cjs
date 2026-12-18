const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { point, curve, svg } = require("./signal-roc.cjs");
test("ROC curves run from no alerts to all alerts", () => {
  for (const d of [0.8, 2, 3]) {
    const points = curve(d);
    assert.deepEqual(points[0], point(0, 0));
    assert.deepEqual(points.at(-1), point(1, 1));
    for (let i = 1; i < points.length; i++) {
      assert.ok(points[i][0] >= points[i - 1][0] - 1e-6);
      assert.ok(points[i][1] <= points[i - 1][1] + 1e-6);
    }
  }
});
test("published ROC diagram matches the model", () => {
  assert.equal(fs.readFileSync(path.join(__dirname, "signal-roc.svg"), "utf8"), svg());
});
