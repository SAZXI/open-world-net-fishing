const fs = require("node:fs");
const path = require("node:path");
const circle = (x, y, fill = "#89e3cf") => `<circle cx="${x}" cy="${y}" r="9" fill="${fill}"/>`;
const square = (x, y) => `<rect x="${x - 8}" y="${y - 8}" width="16" height="16" fill="#ffe08a"/>`;
const line = d => `<path d="${d}" fill="none" stroke="#89e3cf" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>`;
function sheet() {
  const dots = xs => xs.map(x => circle(x, 68)).join("");
  const matrix = fn => Array.from({ length: 8 }, (_, i) => fn(22 + i % 4 * 32, 48 + Math.floor(i / 4) * 40, i)).join("");
  const corners = line("M24 64 V44 H44 M98 44 H118 V64 M24 86 V106 H44 M98 106 H118 V86");
  const panels = [
    ["Proximity", "Equal spacing", dots([16, 40, 64, 88, 112, 136]), "Closer pairs", dots([16, 36, 67, 87, 118, 138])],
    ["Similarity", "Mixed shapes", matrix((x,y,i) => i % 2 ? square(x,y) : circle(x,y)), "Shape groups", matrix((x,y,i) => i < 4 ? circle(x,y) : square(x,y))],
    ["Common region", "No boundary", dots([16, 40, 64, 88, 112, 136]), "Shared regions", `<rect x="5" y="42" width="64" height="52" rx="6" fill="none" stroke="#7392a3"/><rect x="83" y="42" width="64" height="52" rx="6" fill="none" stroke="#7392a3"/>` + dots([16, 36, 57, 94, 115, 136])],
    ["Continuity", "Broken direction", line("M8 101 L61 46 M76 100 L142 67"), "Smooth paths", line("M8 101 Q65 101 83 68 Q103 35 142 35 M8 35 Q65 35 83 68 Q103 101 142 101")],
    ["Closure", "Dispersed corners", line("M12 40 V58 H30 M84 36 H102 V54 M40 104 V122 H58 M120 89 H138 V107"), "Implied shape", corners],
    ["Figure and ground", "Low contrast", `<rect x="16" y="40" width="120" height="62" rx="8" fill="#294655"/>` + circle(76,71,"#355363"), "Clearer contrast", `<rect x="16" y="40" width="120" height="62" rx="8" fill="#294655"/>` + circle(76,71)],
  ];
  const groups = panels.map(([title, a, left, b, right], i) => {
    const x = 16 + (i % 2) * 464, y = 16 + Math.floor(i / 2) * 210;
    return `<g transform="translate(${x} ${y})"><rect width="448" height="194" rx="10" fill="#193646" stroke="#7392a3"/>` +
      `<text x="16" y="27" font-size="19" font-weight="700">${title}</text>` +
      `<g transform="translate(26 30)">${left}</g><g transform="translate(252 30)">${right}</g>` +
      `<text x="102" y="174" text-anchor="middle" font-size="14">${a}</text><text x="328" y="174" text-anchor="middle" font-size="14">${b}</text></g>`;
  });
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 944 646" role="img" aria-labelledby="title desc"><title id="title">Visual grouping study</title><desc id="desc">Six comparisons illustrating proximity, similarity, common region, continuity, closure and figure ground. Descriptions accompany the sheet in the learning guide.</desc><rect width="944" height="646" fill="#102432"/><g fill="#f1f5f9" font-family="system-ui,sans-serif">${groups.join("")}</g></svg>\n`;
}
if (require.main === module) fs.writeFileSync(path.join(__dirname, "perception-sheet.svg"), sheet());
module.exports = { sheet };
