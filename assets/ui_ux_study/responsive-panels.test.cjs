const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { panels, scaleFor, layout } = require("./responsive-panels.js");
const root = path.resolve(__dirname, "../..");
const near = (a, b) => assert.ok(Math.abs(a - b) < 1e-8, a + " != " + b);

test("scaler boundaries match the source formula", () => {
  near(scaleFor(1524, 764), 1);
  near(scaleFor(625, 360), .6);
  near(scaleFor(320, 240), .55);
  assert.equal(scaleFor(1016, 600), 1);
  assert.throws(() => scaleFor(0, 300));
});
test("panel dimensions match the current source offsets", () => {
  for (const [id, file] of [["fishBook", "FishBookUiController"], ["daily", "DailyTasksUiController"], ["quest", "NpcQuestUiController"]]) {
    const source = fs.readFileSync(path.join(root, "src/StarterPlayer/StarterPlayerScripts/Economy", file + ".luau"), "utf8");
    const size = source.match(/modalFrame\.Size = UDim2\.fromOffset\((\d+),\s*(\d+)\)/);
    assert.ok(size, file);
    assert.deepEqual(size.slice(1).map(Number), [panels[id].width, panels[id].height]);
    const close = source.match(/closeBtn\.Size = UDim2\.fromOffset\((\d+),\s*(\d+)\)/);
    assert.deepEqual(close.slice(1).map(Number), [panels[id].close, panels[id].close]);
  }
});
test("safe area can expose overflow despite viewport scaling", () => {
  const result = layout("fishBook", 625, 360, { top: 36, bottom: 0, left: 0, right: 0 });
  near(result.current.h, 338.4);
  near(result.overflow.y, 7.2);
  near(result.close, 16.8);
  near(result.proposed.h, 300);
  assert.equal(result.scrollBody, true);
  assert.equal(result.proposedClose, 44);
});
test("compact phone estimate matches the measured Studio panel bounds", () => {
  const result = layout("fishBook", 666, 374, { top: 58, bottom: 0, left: 0, right: 0 });
  near(result.scale, 374 / 600);
  near(result.current.w, 311.6666666666667);
  near(result.current.h, 351.56);
  near(result.current.x, 177.16666666666666);
  near(result.current.y - 58, -17.78);
  near(result.overflow.y, 17.78);
  near(result.close, 17.453333333333333);
});
test("proposals fit the safe area and reject impossible inputs", () => {
  for (const id of Object.keys(panels)) for (const [w, h] of [[625, 360], [666, 374], [1524, 764]]) {
    const { safe, proposed } = layout(id, w, h);
    assert.ok(proposed.x >= safe.x && proposed.y >= safe.y);
    assert.ok(proposed.x + proposed.w <= safe.x + safe.w && proposed.y + proposed.h <= safe.y + safe.h);
  }
  assert.equal(layout("daily", 50, 50).proposed, null);
  assert.throws(() => layout("daily", 100, 100, { top: 100, bottom: 0, left: 0, right: 0 }));
  assert.throws(() => layout("__proto__", 100, 100));
});
