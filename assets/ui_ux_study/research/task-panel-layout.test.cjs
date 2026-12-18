const { test } = require("node:test");
const assert = require("node:assert/strict");
const { layoutPanel } = require("./task-panel-layout.cjs");
function overlaps(a, b) {
  return a.x < b.x + b.width && b.x < a.x + a.width &&
    a.y < b.y + b.height && b.y < a.y + a.height;
}
test("desktop and phone layouts respect safe insets and minimum control sizes", () => {
  for (const [width, height] of [[1524, 764], [750, 381], [666, 374], [320, 240]]) {
    const insets = { left: 10, right: 10, top: 20, bottom: 12 };
    const result = layoutPanel({ width, height, insets });
    assert.equal(result.supported, true);
    const { panel, rects } = result;
    assert.ok(panel.x >= insets.left && panel.y >= insets.top);
    assert.ok(panel.x + panel.width <= width - insets.right);
    assert.ok(panel.y + panel.height <= height - insets.bottom);
    for (const name of ["close", "daily", "weekly", "claimAll"]) {
      assert.ok(rects[name].width >= 44 && rects[name].height >= 44, name);
    }
    const entries = Object.entries(rects);
    for (let i = 0; i < entries.length; i++) {
      const [name, a] = entries[i];
      assert.ok(a.x >= 0 && a.x + a.width <= panel.width, name);
      if (!result.scrollPanel) assert.ok(a.y + a.height <= panel.height, name);
      for (const [other, b] of entries.slice(i + 1)) assert.equal(overlaps(a, b), false, name + " / " + other);
    }
  }
});
test("compact layouts scroll the list or entire panel when space is limited", () => {
  const phone = layoutPanel({ width: 666, height: 374, titleHeights: [20, 40, 20] });
  assert.equal(phone.scrollList, true);
  assert.equal(phone.scrollPanel, false);
  const small = layoutPanel({ width: 320, height: 240 });
  assert.equal(small.stacked, true);
  assert.equal(small.scrollPanel, true);
  assert.ok(small.contentHeight > small.panel.height);
});
test("rows reserve a scrollbar gutter and the footer action stays compact", () => {
  const result = layoutPanel({ width: 666, height: 374 });
  assert.equal(result.rects.list.width - result.rowWidth, 8);
  assert.equal(result.rowTextWidth + 24 + 96 + 8, result.rowWidth);
  assert.equal(result.rects.claimAll.width, 180);
  assert.equal(result.rects.claimAll.x + 180, result.rects.list.x + result.rects.list.width);
});
test("larger measured text increases content and invalid inputs are rejected", () => {
  const base = layoutPanel({ width: 666, height: 374 });
  const long = layoutPanel({ width: 666, height: 374, titleHeights: [80, 80, 80], headerHeight: 60 });
  assert.ok(long.rows[0] > base.rows[0]);
  assert.ok(long.rects.daily.y > base.rects.daily.y);
  assert.equal(layoutPanel({ width: 150, height: 200 }).supported, false);
  assert.throws(() => layoutPanel({ width: NaN, height: 200 }), RangeError);
});
