// Conditional geometry estimates from the current record-board source.
const modal = { width: 540, height: 430, close: 28, tabHeight: 30 };
function estimate(width, height, applyScale = true) {
  if (![width, height].every(n => Number.isFinite(n) && n > 0)) throw new RangeError("Invalid viewport");
  const raw = Math.min(1, width / 1020, height / 600);
  const scale = !applyScale || raw >= 0.995 ? 1 : Math.max(0.55, raw);
  const w = modal.width * scale, h = modal.height * scale;
  return { scale, width: w, height: h, left: (width - w) / 2, top: (height - h) / 2,
    close: modal.close * scale, tabHeight: modal.tabHeight * scale };
}
if (require.main === module) {
  for (const [width, height] of [[1020, 600], [750, 381], [666, 374]]) {
    for (const scaled of [false, true]) {
      const g = estimate(width, height, scaled);
      console.log(`${width}×${height} scale=${g.scale.toFixed(3)} modal=${g.width.toFixed(1)}×${g.height.toFixed(1)} top=${g.top.toFixed(1)} close=${g.close.toFixed(1)} tab height=${g.tabHeight.toFixed(1)}`);
    }
  }
}
module.exports = { estimate };
