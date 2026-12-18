// Proposed layout in viewport units. Text metrics are supplied by the caller.
function layoutPanel({ width, height, insets = { left: 0, right: 0, top: 0, bottom: 0 },
  titleHeights = [20, 20, 20], headerHeight = 44, summaryHeight = 24 }) {
  const edges = [insets.left, insets.right, insets.top, insets.bottom];
  if (![width, height, ...edges].every(n => Number.isFinite(n) && n >= 0) ||
      !Array.isArray(titleHeights) || !titleHeights.length ||
      !titleHeights.every(n => Number.isFinite(n) && n > 0) ||
      !Number.isFinite(headerHeight) || headerHeight < 44 ||
      !Number.isFinite(summaryHeight) || summaryHeight <= 0) throw new RangeError("Invalid layout input.");
  const w = Math.min(580, width - insets.left - insets.right - 24);
  const h = Math.min(480, height - insets.top - insets.bottom - 24);
  if (w < 200 || h < 68) return { supported: false };
  const panel = { x: insets.left + (width - insets.left - insets.right - w) / 2,
    y: insets.top + (height - insets.top - insets.bottom - h) / 2, width: w, height: h };
  const pad = 12, gap = 8, target = 44, inner = w - pad * 2;
  const rects = {};
  let y = pad;
  const place = (name, x, top, width, height) => { rects[name] = { x, y: top, width, height }; };
  place("title", pad, y, inner - target - gap, headerHeight);
  place("close", pad + inner - target, y, target, target);
  y += headerHeight + gap;
  const tabWidth = (inner - gap) / 2;
  place("daily", pad, y, tabWidth, target);
  place("weekly", pad + tabWidth + gap, y, tabWidth, target);
  y += target + gap;
  place("summary", pad, y, inner, summaryHeight);
  y += summaryHeight + gap;
  const listTop = y;
  const stacked = inner < 380;
  const rowWidth = inner - 8; // Reserve a scrollbar gutter.
  const rowTextWidth = rowWidth - 24 - (stacked ? 0 : 96 + gap);
  const rows = titleHeights.map(titleHeight => {
    // Each row reserves 12 units of padding on both sides.
    const textHeight = titleHeight + gap + 20;
    return 24 + (stacked ? textHeight + gap + target : Math.max(textHeight, target));
  });
  const listContentHeight = rows.reduce((a, b) => a + b, 0) + gap * (rows.length - 1);
  const availableList = h - listTop - gap - target - pad;
  const scrollPanel = availableList < 64;
  const listHeight = scrollPanel ? listContentHeight : Math.min(listContentHeight, availableList);
  place("list", pad, listTop, inner, listHeight);
  y += listHeight + gap;
  const actionWidth = Math.min(180, inner);
  place("claimAll", pad + inner - actionWidth, y, actionWidth, target);
  const contentHeight = y + target + pad;
  return { supported: true, panel, rects, rows, stacked, rowWidth, rowTextWidth, scrollPanel,
    scrollList: !scrollPanel && listContentHeight > listHeight, contentHeight };
}
module.exports = { layoutPanel };
if (require.main === module) {
  for (const [width, height] of [[1524, 764], [750, 381], [666, 374], [320, 240]]) {
    const p = layoutPanel({ width, height, titleHeights: [20, 40, 20] });
    console.log({ viewport: [width, height], panel: p.panel, stacked: p.stacked,
      scrollList: p.scrollList, scrollPanel: p.scrollPanel });
  }
}
