// Proposed geometry in logical pixels. This does not model Roblox text rendering.
function layout({ width, height, insets = { left: 0, right: 0, top: 0, bottom: 0 } }) {
  const edges = [insets.left, insets.right, insets.top, insets.bottom];
  if (![width, height, ...edges].every(n => Number.isFinite(n) && n >= 0)) {
    throw new RangeError("Use finite, nonnegative viewport and inset sizes.");
  }
  const safeWidth = width - insets.left - insets.right;
  const safeHeight = height - insets.top - insets.bottom;
  const panelWidth = Math.min(520, safeWidth - 24);
  const panelHeight = Math.min(480, safeHeight - 24);
  if (panelWidth < 68 || panelHeight < 44) return { supported: false };
  const panel = {
    x: insets.left + (safeWidth - panelWidth) / 2,
    y: insets.top + (safeHeight - panelHeight) / 2,
    width: panelWidth, height: panelHeight,
  };
  const pad = 12, gap = 8, target = 44, inner = panelWidth - 2 * pad;
  const rects = {};
  let y = pad;
  const place = (name, x, w, h) => { rects[name] = { x, y, width: w, height: h }; };
  if (inner >= 140) {
    place("title", pad, inner - target - gap, target);
    place("close", pad + inner - target, target, target);
    y += target + gap;
  } else {
    place("title", pad, inner, 24);
    y += 24 + gap;
    place("close", pad, target, target);
    y += target + gap;
  }
  if (inner >= 3 * 64 + 2 * gap) {
    const w = (inner - 2 * gap) / 3;
    ["sellTab", "netsTab", "upgradesTab"].forEach((name, i) => place(name, pad + i * (w + gap), w, target));
    y += target + gap;
  } else {
    for (const name of ["sellTab", "netsTab", "upgradesTab"]) {
      place(name, pad, inner, target);
      y += target + gap;
    }
  }
  const stacked = inner < 2 * 120 + gap;
  const footerHeight = 24 + gap + (stacked ? 2 * target + gap : target) + pad;
  const listHeight = Math.max(56, panelHeight - y - gap - footerHeight);
  place("list", pad, inner, listHeight);
  y += listHeight + gap;
  place("summary", pad, inner, 24);
  y += 24 + gap;
  if (stacked) {
    place("sellSelected", pad, inner, target);
    y += target + gap;
    place("sellAll", pad, inner, target);
    y += target;
  } else {
    const w = (inner - gap) / 2;
    place("sellSelected", pad, w, target);
    place("sellAll", pad + w + gap, w, target);
    y += target;
  }
  const contentHeight = y + pad;
  return { supported: true, panel, rects, contentHeight, scrollPanel: contentHeight > panelHeight, stacked };
}
if (require.main === module) {
  for (const [width, height] of [[1020, 600], [666, 374], [320, 240]]) {
    const result = layout({ width, height });
    console.log(width, height, JSON.stringify(result, null, 2));
  }
}
module.exports = { layout };
