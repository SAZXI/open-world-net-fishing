const fs = require("node:fs");
const path = require("node:path");
function scene() {
  const shapes = [];
  const rect = (x, y, w, h, fill, stroke = null, radius = 0) => shapes.push({ type: "rect", x, y, w, h, fill, stroke, radius });
  const text = (x, y, value, size = 14, fill = "#e6eef5", bold = false) => shapes.push({ type: "text", x, y, value, size, fill, bold });
  const bg = "#102432", panel = "#193646", border = "#7392a3", muted = "#b0c4d0", accent = "#89e3cf";
  rect(0, 0, 1220, 490, bg);
  text(20, 15, "Record board · layout critique", 24, "#f1f5f9", true);
  text(20, 48, "Illustrative layouts at equal drawing scale", 14, muted);
  const panels = [
    { x: 20, w: 400, title: "Observed pattern", note: "Desktop source and Studio observation" },
    { x: 440, w: 400, title: "Proposed disclosure", note: "Expanded to show all thresholds" },
    { x: 860, w: 340, title: "Compact proposal", note: "Stack labels and values" }
  ];
  for (const [i, p] of panels.entries()) {
    text(p.x, 82, p.title, 18, "#f1f5f9", true);
    text(p.x, 108, p.note, 12, muted);
    rect(p.x, 136, p.w, 326, panel, border, 12);
    text(p.x + 12, 146, "Career records", 17, "#f1f5f9", true);
    const tabs = ["Mine", "Server", "Season"];
    const tabWidth = (p.w - 40) / 3;
    tabs.forEach((tab, j) => {
      const tx = p.x + 12 + j * (tabWidth + 8);
      rect(tx, 176, tabWidth, 30, j === 2 ? "#315d60" : bg, j === 2 ? accent : border, 5);
      text(tx + 8, 182, tab, 13, j === 2 ? accent : muted, j === 2);
    });
    rect(p.x + 12, 216, p.w - 24, 78, bg, border, 6);
    text(p.x + 22, 224, "Bronze 1", 16, accent, true);
    text(p.x + 22, 247, "240 / 500 RP", 13);
    rect(p.x + 22, 274, p.w - 44, 6, panel, null, 3);
    rect(p.x + 22, 274, (p.w - 44) * 0.48, 6, accent, null, 3);
    if (i === 0) {
      rect(p.x + 12, 306, p.w - 24, 42, bg, border, 5);
      text(p.x + 20, 312, "Month thresholds", 13, muted);
      text(p.x + 20, 328, "Sil 2k · Gol 6k · Pla 12k · Dia 20k · …", 12);
      text(p.x + 12, 366, "Later thresholds are hidden.", 13, muted);
    } else {
      rect(p.x + 12, 306, p.w - 24, 32, bg, border, 5);
      text(p.x + 20, 311, "−  Monthly rank thresholds", 13, accent, true);
      if (i === 1) {
        ["Silver · 2,000 RP", "Gold · 6,000 RP", "Platinum · 12,000 RP", "Diamond · 20,000 RP", "Master · 32,000 RP"]
          .forEach((label, j) => text(p.x + 22, 342 + j * 22, label, 13));
      } else {
        [["Silver", "2,000 RP"], ["Gold", "6,000 RP"], ["Platinum", "12,000 RP"]].forEach(([name, value], j) => {
          text(p.x + 22, 344 + j * 34, name, 12, muted);
          text(p.x + 22, 357 + j * 34, value, 13, "#e6eef5", true);
        });
        text(p.x + 22, 447, "More rows below ↓", 12, muted);
      }
    }
  }
  return shapes;
}
function escape(value) { return String(value).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/"/g, "&quot;"); }
function svg() {
  const body = scene().map(s => s.type === "rect"
    ? `<rect x="${s.x}" y="${s.y}" width="${s.w}" height="${s.h}" rx="${s.radius}" fill="${s.fill}" stroke="${s.stroke || "none"}"/>`
    : `<text x="${s.x}" y="${s.y + s.size}" font-size="${s.size}" font-weight="${s.bold ? 700 : 400}" fill="${s.fill}">${escape(s.value)}</text>`).join("\n");
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1220 490" role="img" aria-labelledby="title desc"><title id="title">Record board layout critique</title><desc id="desc">An illustrative truncated threshold row beside expanded and compact proposals.</desc><g font-family="Segoe UI, sans-serif">\n${body}\n</g></svg>\n`;
}
if (require.main === module) {
  fs.writeFileSync(path.join(__dirname, "record-board-sheet.svg"), svg());
  fs.writeFileSync(path.join(__dirname, "record-board-sheet.json"), JSON.stringify(scene()));
}
module.exports = { scene, svg };
