// Source-based geometry estimate. Roblox rendering and text metrics need Studio verification.
const baseline = {
  modal: [436, 396], title: [18, 14, 142, 24], tabs: [148, 12, 196, 28],
  close: [394, 12, 28, 28], list: [16, 72, 404, 260],
  selected: [16, 344, 192, 38], all: [258, 344, 164, 38],
  row: [16, 72, 398, 42], sellOne: [358, 80, 48, 26],
};
function scaleFor(width, height) {
  return Math.max(0.55, Math.min(1, width / 1020, height / 600));
}
function overlap(a, b) {
  return [
    Math.max(0, Math.min(a[0] + a[2], b[0] + b[2]) - Math.max(a[0], b[0])),
    Math.max(0, Math.min(a[1] + a[3], b[1] + b[3]) - Math.max(a[1], b[1])),
  ];
}
function estimate(width, height) {
  const scale = scaleFor(width, height);
  const sizes = Object.fromEntries(Object.entries(baseline).map(([key, rect]) => [
    key, rect.map(n => n * scale),
  ]));
  return { scale, sizes, titleTabOverlap: overlap(sizes.title, sizes.tabs) };
}
if (require.main === module) {
  for (const [width, height] of [[1020, 600], [750, 381], [666, 374], [500, 300]]) {
    const { scale, sizes, titleTabOverlap } = estimate(width, height);
    const dimensions = rect => rect.slice(-2).map(n => n.toFixed(1)).join(" × ");
    console.log(`${width} × ${height}  scale ${scale.toFixed(4)}  modal ${dimensions(sizes.modal)}  sell one ${dimensions(sizes.sellOne)}  header overlap ${titleTabOverlap.map(n => n.toFixed(1)).join(" × ")}`);
  }
}
module.exports = { baseline, scaleFor, overlap, estimate };
