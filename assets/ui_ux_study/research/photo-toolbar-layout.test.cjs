const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { current, proposal, wrap } = require("./photo-toolbar-layout.cjs");

test("current dimensions match the photo controller source", () => {
  const file = path.resolve(__dirname, "../../../src/StarterPlayer/StarterPlayerScripts/Economy/PhotoModeController.luau");
  const source = fs.readFileSync(file, "utf8");
  assert.ok(source.includes(`barBounds.MaxSize = Vector2.new(${current.barWidth}, ${current.barHeight})`));
  assert.ok(source.includes(`controlBar.Size = UDim2.new(1, -24, 0, ${current.barHeight})`));
  assert.ok(source.includes(`btn.Size = UDim2.new(width / 358, -4, 0, ${current.buttonHeight})`));
  assert.ok(source.includes(`layout.Padding = UDim.new(0, ${current.gap})`));
  const widths = [...source.matchAll(/makeBarBtn\("[^"]+", [^\n]+?, (\d+), Color3/g)].map(m => Number(m[1]));
  assert.deepEqual(widths, current.widths);
});

test("proposed controls wrap without exceeding the available width", () => {
  for (const width of [640, 320, 240]) {
    const result = wrap(width, proposal);
    assert.deepEqual(result.rows.flat(), proposal.widths);
    for (const row of result.rows) {
      const used = row.reduce((a, b) => a + b, 0) + proposal.gap * (row.length - 1);
      assert.ok(used + 2 * proposal.padding <= width);
    }
  }
  assert.equal(wrap(640, proposal).rows.length, 1);
  assert.equal(wrap(320, proposal).rows.length, 2);
});

test("impossible and invalid dimensions are explicit", () => {
  assert.equal(wrap(100, proposal), null);
  assert.throws(() => wrap(NaN, proposal), RangeError);
  assert.throws(() => wrap(320, { ...proposal, gap: -1 }), RangeError);
});
