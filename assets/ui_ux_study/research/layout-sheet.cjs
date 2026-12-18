const fs = require("node:fs");
const path = require("node:path");
const { layout } = require("../market-reflow.cjs");

const viewports = [[1020, 600], [666, 374], [320, 240]];
const labels = { title: "Fish market", close: "×", sellTab: "Sell", netsTab: "Nets", upgradesTab: "Upgrades",
  summary: "Selected 2 · 340 coins", sellSelected: "Sell selected", sellAll: "Sell all" };
function escape(s) { return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/"/g, "&quot;"); }
function sheet() {
  let x = 20;
  const panels = viewports.map(([width, height], i) => {
    const result = layout({ width, height });
    const { panel, rects } = result;
    const start = x;
    x += panel.width + 20;
    const elements = Object.entries(rects).map(([name, r]) => {
      const fill = name === "sellSelected" ? "#89e3cf" : name === "list" ? "#102432" : "#214554";
      const shape = `<rect x="${r.x}" y="${r.y}" width="${r.width}" height="${r.height}" rx="5" fill="${fill}" stroke="#7392a3"/>`;
      if (name === "list") {
        const rows = ["Silver Minnow", "Harbor Perch", "Reef Snapper"].map((label, j) =>
          `<rect x="${r.x + 4}" y="${r.y + 4 + j * 50}" width="${r.width - 8}" height="44" rx="4" fill="${j === 0 ? "#23554e" : "#193646"}"/><text x="${r.x + 10}" y="${r.y + 30 + j * 50}" font-size="13">${label}</text>`).join("");
        return shape + `<g clip-path="url(#list${i})">${rows}</g>`;
      }
      const text = labels[name] || name;
      const centered = name !== "title" && name !== "summary";
      return shape + `<text x="${centered ? r.x + r.width / 2 : r.x + 4}" y="${r.y + r.height / 2}" dominant-baseline="middle" text-anchor="${centered ? "middle" : "start"}" font-size="${name === "summary" ? 12 : 14}" fill="${name === "sellSelected" ? "#102432" : "#f1f5f9"}">${escape(text)}</text>`;
    }).join("");
    const list = rects.list;
    return `<g transform="translate(${start} 70)"><text y="-35" font-size="18" font-weight="700">${width} × ${height}</text>` +
      `<text y="-14" font-size="12">Panel ${panel.width} × ${panel.height}${result.scrollPanel ? " · scrolls" : ""}</text>` +
      `<defs><clipPath id="panel${i}"><rect width="${panel.width}" height="${panel.height}" rx="8"/></clipPath>` +
      `<clipPath id="list${i}"><rect x="${list.x}" y="${list.y}" width="${list.width}" height="${list.height}"/></clipPath></defs>` +
      `<rect width="${panel.width}" height="${panel.height}" rx="8" fill="#193646" stroke="#7392a3"/>` +
      `<g clip-path="url(#panel${i})">${elements}</g></g>`;
  });
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${x} 570" role="img" aria-labelledby="title desc">` +
    `<title id="title">Measured market layout study</title><desc id="desc">Three panels at the same logical scale. The smallest panel scrolls to reach its footer.</desc>` +
    `<rect width="${x}" height="570" rx="12" fill="#102432"/><g fill="#f1f5f9" font-family="system-ui,sans-serif">${panels.join("")}</g></svg>\n`;
}
if (require.main === module) fs.writeFileSync(path.join(__dirname, "layout-sheet.svg"), sheet());
module.exports = { sheet };
