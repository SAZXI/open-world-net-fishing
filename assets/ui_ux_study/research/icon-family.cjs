const fs = require("node:fs");
const path = require("node:path");

// Paths use a 24-unit artboard. The sheet shows the same geometry at several sizes.
function gearPath() {
  const points = [];
  for (let tooth = 0; tooth < 8; tooth++) {
    for (const [offset, radius] of [[-0.42, 7.5], [-0.23, 10], [0.23, 10], [0.42, 7.5]]) {
      const angle = (tooth + offset) * Math.PI / 4;
      points.push([12 + radius * Math.cos(angle), 12 + radius * Math.sin(angle)].map(n => +n.toFixed(2)).join(" "));
    }
  }
  return "M" + points.join("L") + "z";
}
const icons = {
  sell: '<path d="M3 12 12 3h8v8l-9 9z"/><circle cx="16.5" cy="6.5" r="1.25"/>',
  collection: '<rect x="5" y="3" width="15" height="18" rx="2"/><path d="M8 3v18M10 12q2.5-4 5 0l2-2v4l-2-2q-2.5 4-5 0z"/>',
  net: '<path d="M12 3Q8 6 4 15q8 7 16 0Q16 6 12 3zM4 15q8-6 16 0M12 3 9 17M12 3l3 14M7 10l8 7M17 10l-8 7"/>',
  "net-basket": '<path d="M4 5h16l-3 14H7zM5 10l13 6M6 15l8 4M10 5l9 5M19 10 7 16M17 15l-8 4M14 5 5 10"/>',
  settings: `<path d="${gearPath()}"/><circle cx="12" cy="12" r="3"/>`,
};
const smallIcons = {
  collection: '<rect x="5" y="3" width="15" height="18" rx="2"/><path d="M8 5v14M10 12q2.5-4 5 0l2-2v4l-2-2q-2.5 4-5 0z"/>',
  net: '<path d="M12 3Q8 6 4 15q8 7 16 0Q16 6 12 3zM4 15q8-6 16 0M12 3v13"/>',
  "net-basket": '<path d="M4 5h16l-3 14H7zM5 9l13 7M19 9 6 16"/>',
};

function drawing(name, small = false) {
  if (!Object.hasOwn(icons, name)) throw new RangeError("Unknown icon.");
  return `<g fill="none" stroke="currentColor" stroke-width="${small ? 1.7 : 2}" stroke-linecap="round" stroke-linejoin="round">${small ? smallIcons[name] || icons[name] : icons[name]}</g>`;
}
function standalone(name, small = false) {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">${drawing(name, small)}</svg>\n`;
}
function sheet() {
  const samples = [[16, false, "16 regular"], [16, true, "16 tuned"], [20, true, "20 tuned"], [24, false, "24"], [32, false, "32"]];
  const panels = ["light", "dark"].map((theme, t) => {
    const bg = t ? "#102432" : "#f1f5f9", fg = t ? "#f1f5f9" : "#102432";
    const rows = Object.keys(icons).map((name, r) => {
      const marks = samples.map(([size, small], i) =>
        `<g transform="translate(${160 + i * 110} ${58 + r * 60 + (32 - size) / 2}) scale(${size / 24})">${drawing(name, small)}</g>`
      ).join("");
      return `<text x="20" y="${80 + r * 60}" font-size="15">${name}</text>${marks}`;
    }).join("");
    const labels = samples.map(([, , label], i) => `<text x="${160 + i * 110}" y="42" font-size="13">${label}</text>`).join("");
    return `<g transform="translate(0 ${t * 380})" color="${fg}" fill="${fg}"><rect width="730" height="370" rx="10" fill="${bg}"/><text x="20" y="28" font-size="16" font-weight="bold">${theme}</text>${labels}${rows}</g>`;
  }).join("");
  return `<svg xmlns="http://www.w3.org/2000/svg" width="730" height="750" viewBox="0 0 730 750" role="img" aria-labelledby="title"><title id="title">Icon family at several sizes on light and dark surfaces</title><g font-family="system-ui,sans-serif">${panels}</g></svg>\n`;
}
if (require.main === module) {
  const dir = path.join(__dirname, "icon-family");
  fs.mkdirSync(dir, { recursive: true });
  for (const name of Object.keys(icons)) {
    fs.writeFileSync(path.join(dir, name + ".svg"), standalone(name));
    fs.writeFileSync(path.join(dir, name + "-small.svg"), standalone(name, true));
  }
  fs.writeFileSync(path.join(__dirname, "icon-family.svg"), sheet());
}
module.exports = { icons, drawing, standalone, sheet };
