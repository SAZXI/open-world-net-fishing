const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { estimate } = require("./record-board-layout.cjs");
test("conditional estimates include unscaled clipping and smaller touch controls", () => {
  assert.equal(estimate(666, 374, false).top, -28);
  const scaled = estimate(666, 374);
  assert.ok(scaled.top > 0);
  assert.ok(scaled.close < 28 && scaled.tabHeight < 30);
  assert.equal(estimate(1020, 600).scale, 1);
  assert.throws(() => estimate(0, 374), RangeError);
});
test("geometry assumptions match the current source declarations", () => {
  const root = path.resolve(__dirname, "../../..");
  const board = fs.readFileSync(path.join(root, "src/StarterPlayer/StarterPlayerScripts/Economy/RecordBoardUiController.luau"), "utf8");
  const scaler = fs.readFileSync(path.join(root, "src/StarterPlayer/StarterPlayerScripts/ResponsiveHud.client.luau"), "utf8");
  assert.match(board, /modalFrame\.Size = UDim2\.fromOffset\(540, 430\)/);
  assert.match(board, /closeBtn\.Size = UDim2\.fromOffset\(28, 28\)/);
  assert.match(board, /myTabBtn\.Size = UDim2\.fromOffset\(128, 30\)/);
  assert.match(scaler, /TARGET_WIDTH = 1020/);
  assert.match(scaler, /TARGET_HEIGHT = 600/);
  assert.match(scaler, /MIN_SCALE = 0\.55/);
  assert.match(scaler, /RecordBoardHUD = true/);
});
