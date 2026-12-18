const data = require("./task-title-measurements.json");
const { layoutPanel } = require("./task-panel-layout.cjs");
function review(width, height, fontSize) {
  const base = layoutPanel({ width, height });
  if (!base.supported) return base;
  const textWidth = base.rowTextWidth;
  const measured = data.rows.map(row => ({ title: row.title,
    measurement: row.measurements.find(m => m.size === fontSize && m.width === textWidth) }));
  if (measured.some(row => !row.measurement)) {
    return { supported: false, reason: "Measure text at this width and font size first.", textWidth };
  }
  const tallest = [...measured].sort((a, b) => b.measurement.y - a.measurement.y).slice(0, 3);
  const layout = layoutPanel({ width, height, titleHeights: tallest.map(r => r.measurement.y) });
  return { supported: true, textWidth, tallest: tallest.map(r => ({
    title: r.title, height: r.measurement.y })), scrollList: layout.scrollList, scrollPanel: layout.scrollPanel,
    contentHeight: layout.contentHeight };
}
module.exports = { review };
if (require.main === module) {
  for (const [width, height] of [[666, 374], [320, 240]]) {
    for (const size of [16, 18, 20]) console.log({ width, height, size, ...review(width, height, size) });
  }
}
