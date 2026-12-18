// Teaching geometry in Roblox offset units. Text widths and device scaling need runtime measurement.
const current = {
  barWidth: 420, barHeight: 40, buttonHeight: 28, gap: 8,
  widths: [56, 74, 56, 96, 76],
};
const proposal = { gap: 8, padding: 12, height: 44, widths: [64, 104, 64, 112, 88] };

function wrap(available, { gap, padding, height, widths }) {
  if (![available, gap, padding, height, ...widths].every(Number.isFinite) ||
      available <= 0 || gap < 0 || padding < 0 || height <= 0 || !widths.length || widths.some(w => w <= 0)) {
    throw new RangeError("Use finite positive dimensions and nonnegative spacing.");
  }
  const inner = available - 2 * padding;
  if (widths.some(w => w > inner)) return null;
  const rows = [];
  let row = [], used = 0;
  for (const width of widths) {
    if (row.length && used + gap + width > inner) {
      rows.push(row);
      row = [];
      used = 0;
    }
    used += (row.length ? gap : 0) + width;
    row.push(width);
  }
  rows.push(row);
  return { rows, height: 2 * padding + rows.length * height + (rows.length - 1) * gap };
}

if (require.main === module) {
  const controls = current.widths.reduce((a, b) => a + b, 0) + current.gap * (current.widths.length - 1);
  console.log({ currentControlWidth: controls, currentBarWidth: current.barWidth });
  for (const safeWidth of [640, 320, 240]) {
    console.log({ safeWidth, currentBarOverflow: Math.max(0, current.barWidth - safeWidth), proposed: wrap(safeWidth, proposal) });
  }
}
module.exports = { current, proposal, wrap };
