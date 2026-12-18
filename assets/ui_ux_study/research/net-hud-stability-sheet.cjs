const fs = require('node:fs');
const path = require('node:path');
const { layout } = require('../net-hud-layout.js');
const WIDTH = 1408, HEIGHT = 1030;
function shapes() {
  const out = [];
  const rect = (x, y, w, h, fill, radius = 0, stroke = null) => out.push({ type: 'rect', x, y, w, h, fill, radius, stroke });
  const text = (x, y, value, size, fill = '#edf5f8', center = false, bold = false) =>
    out.push({ type: 'text', x, y, value, size, fill, center, bold });
  rect(0, 0, WIDTH, HEIGHT, '#102432');
  text(24, 14, 'Fishing HUD · position stability', 27, '#edf5f8', false, true);
  text(24, 53, 'Modern phone · compare idle and soaking when Cancel appears', 16, '#b9cdd6');
  for (const [col, variant] of ['larger', 'stable'].entries()) {
    for (const [row, phase] of ['idle', 'soaking'].entries()) {
      const x = 24 + col * 700, y = 91 + row * 453;
      const data = layout('modern', phase, variant);
      text(x, y, `${variant === 'stable' ? 'Stable positions' : 'Adaptive rows'} · ${phase}`, 19, '#8ce5ce', false, true);
      const top = y + 32;
      rect(x, top, data.width, data.height * .43, '#91c4dc');
      rect(x, top + data.height * .43, data.width, data.height * .26, '#2699bc');
      rect(x, top + data.height * .69, data.width, data.height * .31, '#75a66c');
      for (const t of data.touch) {
        out.push({ type: 'ellipse', x: x + t.x, y: top + t.y, w: t.w, h: t.h, fill: '#345767', stroke: '#a8c8d3' });
        text(x + t.x + t.w / 2, top + t.y + t.h / 2 - 7, t === data.touch[0] ? 'Move' : 'Jump', 13, '#edf5f8', true);
      }
      for (const b of data.buttons) {
        rect(x + b.x, top + b.y, b.w, b.h, '#183343', 16, '#8ce5ce');
        text(x + b.x + b.w / 2, top + b.y + b.h / 2 - 8, b.id === 'Net' ? 'Twine Net · 0/5' : b.id, 15, '#edf5f8', true);
      }
      const idle = layout('modern', 'idle', variant).buttons;
      const active = layout('modern', 'soaking', variant).buttons;
      const movements = idle.map(b => {
        const n = active.find(a => a.id === b.id);
        return `${b.id} ${Math.hypot(n.x - b.x, n.y - b.y).toFixed(1)}`;
      }).join(' · ');
      text(x, top + data.height + 6, row === 0 ? `${data.rows} row(s) · 48-unit targets` : 'Idle to soaking displacement · ' + movements, 14, '#b9cdd6');
    }
  }
  text(24, 1000, 'Schematic only · verify reach, focus and scene obstruction with actual players.', 15, '#b9cdd6');
  return out;
}
if (require.main === module) fs.writeFileSync(path.join(__dirname, 'net-hud-stability-sheet.json'), JSON.stringify(shapes()));
module.exports = { shapes, WIDTH, HEIGHT };
