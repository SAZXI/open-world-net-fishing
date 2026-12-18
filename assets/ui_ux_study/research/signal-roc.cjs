const fs = require("node:fs");
const path = require("node:path");
const { normalCdf, optimalThreshold, evaluate } = require("./signal-detection.cjs");
const plot = { x: 80, y: 60, width: 570, height: 320 };
function point(fa, hit) { return [plot.x + fa * plot.width, plot.y + (1 - hit) * plot.height]; }
function curve(separation) {
  const points = [point(0, 0)];
  for (let i = 100; i >= -100; i--) {
    const threshold = i / 20;
    points.push(point(normalCdf(-threshold), normalCdf(separation - threshold)));
  }
  points.push(point(1, 1));
  return points;
}
function svg() {
  const colors = ["#f2ca78", "#89e3cf", "#91baff"];
  const curves = [0.8, 2, 3].map((d, i) => {
    const points = curve(d).map(p => p.map(n => n.toFixed(2)).join(",")).join(" ");
    return `<polyline points="${points}" stroke="${colors[i]}" stroke-width="3" fill="none"/>`;
  }).join("\n");
  const grid = [0, 0.25, 0.5, 0.75, 1].map(n => {
    const [x, y] = point(n, n);
    return `<path d="M ${x} 60 V 380 M 80 ${y} H 650" stroke="#345262" fill="none"/><text x="${x}" y="400" text-anchor="middle">${n}</text><text x="68" y="${y + 4}" text-anchor="end">${n}</text>`;
  }).join("\n");
  const params = { separation: 2, prevalence: 0.1, missCost: 10, falseAlarmCost: 1 };
  const threshold = optimalThreshold(params), rates = evaluate({ ...params, threshold });
  const [cx, cy] = point(rates.falseAlarmRate, rates.hitRate);
  const legend = [0.8, 2, 3].map((d, i) => `<text x="${100 + i * 170}" y="450" fill="${colors[i]}">━  d′ = ${d}</text>`).join("");
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 710 475" role="img" aria-labelledby="title desc">
<title id="title">Signal detection ROC curves</title><desc id="desc">Three modeled curves compare separation values. The white marker shows a cost-based threshold for separation two.</desc>
<rect width="710" height="475" rx="12" fill="#102432"/>
<g font-family="Segoe UI, sans-serif" fill="#e6eef5" font-size="13">
<text x="24" y="32" font-size="21" font-weight="700">Alert detection tradeoffs</text>
${grid}
<path d="M 80 380 L 650 60" stroke="#b0c4d0" stroke-dasharray="5 5" fill="none"/>
${curves}
<circle cx="${cx.toFixed(2)}" cy="${cy.toFixed(2)}" r="5" fill="#ffffff" stroke="#102432"/>
<text x="${cx + 10}" y="${cy + 18}">Cost-based threshold</text>
<text x="365" y="423" text-anchor="middle">False alarm rate</text>
<text transform="translate(20 220) rotate(-90)" text-anchor="middle">Hit rate</text>
${legend}
</g></svg>\n`;
}
if (require.main === module) fs.writeFileSync(path.join(__dirname, "signal-roc.svg"), svg());
module.exports = { point, curve, svg };
