const fs = require('node:fs');
const path = require('node:path');
const { layout } = require('../net-hud-layout.js');
const WIDTH = 1408, HEIGHT = 1030;
function shapes() {
  const out = [];
  const rect = (x, y, w, h, fill, radius = 0, stroke = null) => out.push({ type: 'rect', x, y, w, h, fill, radius, stroke });
  const ellipse = (x, y, w, h, fill, stroke = null) => out.push({ type: 'ellipse', x, y, w, h, fill, stroke });
  const text = (x, y, value, size, fill = '#edf5f8', center = false, bold = false) =>
    out.push({ type: 'text', x, y, value, size, fill, center, bold });
  rect(0, 0, WIDTH, HEIGHT, '#102432');
  text(24, 14, 'Fishing HUD · touch target comparison', 27, '#edf5f8', false, true);
  text(24, 53, 'Challenge state · diagrams use client coordinates · proposal is illustrative', 16, '#b9cdd6');
  for (const [row, device] of ['modern', 'compact'].entries()) {
    for (const [col, variant] of ['current', 'larger'].entries()) {
      const x = 24 + col * 700, y = 91 + row * 453;
      const data = layout(device, 'challenge', variant);
      text(x, y, `${device === 'modern' ? 'Modern' : 'Compact'} phone · ${variant === 'current' ? 'current estimate' : 'larger targets'}`, 19, '#8ce5ce', false, true);
      const sy = y + 32, sx = x;
      rect(sx, sy, data.width, data.height * .43, '#91c4dc');
      rect(sx, sy + data.height * .43, data.width, data.height * .26, '#2699bc');
      rect(sx, sy + data.height * .69, data.width, data.height * .31, '#75a66c');
      for (const t of data.touch) {
        ellipse(sx + t.x, sy + t.y, t.w, t.h, '#345767', '#a8c8d3');
        text(sx + t.x + t.w / 2, sy + t.y + t.h / 2 - 7, t === data.touch[0] ? 'Move' : 'Jump', 13, '#edf5f8', true);
      }
      for (const b of data.buttons) {
        rect(sx + b.x, sy + b.y, b.w, b.h, '#183343', Math.min(16, b.h / 2), variant === 'larger' ? '#8ce5ce' : null);
        const label = b.id === 'Net' ? 'Twine Net · 0/5' : b.id === 'Challenge' ? 'Tap!' : b.id;
        const size = variant === 'current' ? 13 * data.scale : 15;
        text(sx + b.x + b.w / 2, sy + b.y + b.h / 2 - size / 2, label, size, '#edf5f8', true);
      }
      const b = data.bar;
      rect(sx + b.x, sy + b.y, b.w, b.h, '#203746', 4);
      rect(sx + b.x + b.w * .44, sy + b.y + 1, b.w * .38, b.h - 2, '#3b9d81', 2);
      rect(sx + b.x + b.w * .55, sy + b.y + 1, b.w * .16, b.h - 2, '#ffd65c', 2);
      rect(sx + b.x + b.w * .5, sy + b.y - 1, 3, b.h + 2, '#ffffff');
      text(x, sy + data.height + 6, `${data.width} × ${data.height} · ${data.rows} row(s) · button height ${data.buttons[0].h.toFixed(1)}`, 14, '#b9cdd6');
    }
  }
  text(24, 1000, 'Touch circles show sampled controls. Check gesture regions, safe areas and real input in Studio.', 15, '#b9cdd6');
  return out;
}
if (require.main === module) {
  fs.writeFileSync(path.join(__dirname, 'net-hud-sheet.json'), JSON.stringify(shapes()));
}
module.exports = { shapes, WIDTH, HEIGHT };
