// Geometry estimates from DailyTasksUiController and ResponsiveHud.
// The scaled case assumes UIScale actually affects these objects uniformly.
function estimate(width, height, applyScale) {
  if (![width, height].every(n => Number.isFinite(n) && n > 0)) {
    throw new RangeError("Viewport dimensions must be positive and finite.");
  }
  const raw = Math.min(1, width / 1020, height / 600);
  const scale = applyScale && raw < 0.995 ? Math.max(0.55, raw) : 1;
  const panel = { x: (width - 440 * scale) / 2, y: (height - 412 * scale) / 2,
    width: 440 * scale, height: 412 * scale };
  return { scale, panel, clipped: panel.x < 0 || panel.y < 0,
    claim: { width: 96 * scale, height: 30 * scale },
    close: { width: 28 * scale, height: 28 * scale },
    pill: { x: width - 454 * scale, width: 122 * scale, height: 36 * scale } };
}
module.exports = { estimate };
if (require.main === module) {
  for (const [width, height] of [[1020, 600], [750, 381], [666, 374]]) {
    for (const scaled of [false, true]) {
      console.log({ width, height, scaled, ...estimate(width, height, scaled) });
    }
  }
}
