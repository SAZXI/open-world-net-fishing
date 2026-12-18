const { test } = require("node:test");
const assert = require("node:assert/strict");
const { layout } = require("./market-reflow.cjs");

test("compact layout retains target sizes and a scrollable list", () => {
  const result = layout({ width: 666, height: 374 });
  assert.equal(result.supported, true);
  assert.equal(result.rects.close.width, 44);
  assert.equal(result.rects.sellSelected.height, 44);
  assert.equal(result.rects.list.height, 138);
  assert.equal(result.scrollPanel, false);
});
test("short screens allow the entire panel to scroll", () => {
  const result = layout({ width: 320, height: 240 });
  assert.equal(result.scrollPanel, true);
  assert.ok(result.contentHeight > result.panel.height);
});
test("controls stay inside content without overlapping across viewport sizes", () => {
  for (const width of [100, 180, 240, 320, 666, 1020]) {
    for (const height of [100, 240, 374, 600]) {
      const result = layout({ width, height, insets: { left: 4, right: 4, top: 8, bottom: 8 } });
      if (!result.supported) continue;
      const rects = Object.entries(result.rects);
      for (const [name, r] of rects) {
        assert.ok(r.x >= 0 && r.y >= 0 && r.x + r.width <= result.panel.width + 1e-8);
        assert.ok(r.y + r.height <= result.contentHeight + 1e-8);
        if (/Tab|close|sellSelected|sellAll/.test(name)) assert.ok(r.width >= 44 && r.height >= 44);
        for (const [other, s] of rects) {
          if (name === other) continue;
          const w = Math.min(r.x + r.width, s.x + s.width) - Math.max(r.x, s.x);
          const h = Math.min(r.y + r.height, s.y + s.height) - Math.max(r.y, s.y);
          assert.ok(w <= 1e-8 || h <= 1e-8, `${name} overlaps ${other}`);
        }
      }
    }
  }
});
test("invalid and unusably small viewports are handled explicitly", () => {
  assert.throws(() => layout({ width: NaN, height: 100 }), RangeError);
  assert.equal(layout({ width: 50, height: 50 }).supported, false);
});
