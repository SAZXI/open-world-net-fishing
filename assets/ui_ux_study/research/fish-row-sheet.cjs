const fs = require("node:fs");
const path = require("node:path");

const colors = { bg: "#102432", surface: "#193646", text: "#f1f5f9",
  border: "#7392a3", accent: "#89e3cf", focus: "#ffe08a", muted: "#e0e9ef" };
const escape = text => String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/"/g, "&quot;");
const label = (x, y, text, size, color = colors.text, weight = 400) =>
  `<text x="${x}" y="${y}" font-size="${size}" fill="${color}" font-weight="${weight}">${escape(text)}</text>`;

function row({ x, y, width, state = "default", compact = false, name = "Harbor Perch" }) {
  if (!["default", "selected", "focus", "selected-focus", "unavailable"].includes(state) || width < 260) throw new RangeError("Invalid row");
  const height = compact ? 92 : 64;
  const selected = state === "selected" || state === "selected-focus";
  const focus = state === "focus" || state === "selected-focus";
  const edge = selected ? colors.accent : colors.border;
  const fill = selected ? "#214c4b" : colors.surface;
  const markX = x + width - 34;
  if (compact) {
    const mark = `<rect x="${x+12}" y="${y+20}" width="20" height="20" rx="4" fill="${selected ? colors.accent : colors.bg}" stroke="${edge}"/>
      ${selected ? `<path d="M${x+16} ${y+30} l4 4 8 -9" fill="none" stroke="${colors.bg}" stroke-width="2.5" stroke-linecap="round"/>` : ""}`;
    const parts = name.split("|");
    return `<g>${focus ? `<rect x="${x-4}" y="${y-4}" width="${width+8}" height="${height+8}" rx="14" fill="none" stroke="${colors.focus}" stroke-width="3"/>` : ""}
      <rect x="${x}" y="${y}" width="${width}" height="${height}" rx="10" fill="${fill}" stroke="${edge}"/>
      ${mark}${parts.map((part,i)=>label(x+44,y+25+i*20,part,17,colors.text,700)).join("")}
      ${label(x+44,y+69,state === "unavailable" ? "Unavailable" : "1.3 kg · 120 coins",14,colors.muted)}
    </g>`;
  }
  const icon = `<g transform="translate(${x + 14} ${y + 19})" fill="${colors.accent}">
    <path d="M0 10 L8 3 Q18 0 25 10 Q18 20 8 17 Z M0 10 L-7 3 L-7 17 Z"/>
    <circle cx="20" cy="8" r="1.7" fill="${colors.bg}"/></g>`;
  return `<g>${focus ? `<rect x="${x-4}" y="${y-4}" width="${width+8}" height="${height+8}" rx="14" fill="none" stroke="${colors.focus}" stroke-width="3"/>` : ""}
    <rect x="${x}" y="${y}" width="${width}" height="${height}" rx="10" fill="${fill}" stroke="${edge}" stroke-width="${selected ? 2 : 1}"/>
    ${icon}
    ${label(x+52,y+27,name,17,colors.text,700)}
    ${label(x+52,y+49,state === "unavailable" ? "Unavailable" : "1.3 kg · 120 coins",14,colors.muted)}
    <rect x="${markX}" y="${y+21}" width="20" height="20" rx="4" fill="${selected ? colors.accent : colors.bg}" stroke="${edge}"/>
    ${selected ? `<path d="M${markX+4} ${y+31} l4 4 8 -9" fill="none" stroke="${colors.bg}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>` : ""}
  </g>`;
}

function sheet() {
  const states = ["default", "selected", "focus", "unavailable"];
  const examples = states.map((state, i) => {
    const x = i % 2 ? 624 : 32, y = i < 2 ? 140 : 280;
    return label(x,y-12,state[0].toUpperCase()+state.slice(1),16,colors.muted,700) + row({x,y,width:544,state});
  }).join("");
  return `<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="630" viewBox="0 0 1200 630" role="img" aria-labelledby="title desc">
  <title id="title">Fish row component study</title><desc id="desc">Default, selected, keyboard focus and unavailable row states, with a compact layout example.</desc>
  <rect width="1200" height="630" fill="${colors.bg}"/>
  <g font-family="Segoe UI,Arial,sans-serif">
  ${label(32,32,"DRIFT ISLES  /  COMPONENT STUDY",14,colors.accent,700)}
  ${label(32,73,"Fish row",34,colors.text,700)}
  ${label(32,101,"State and layout reference · 44-unit minimum target is a design proposal",17,colors.muted)}
  ${examples}
  ${label(32,411,"Compact arrangement",19,colors.text,700)}
  ${row({x:32,y:428,width:300,state:"selected",compact:true,name:"Northern Harbor|Perch"})}
  ${label(624,411,"Selected + focus",19,colors.text,700)}
  ${row({x:624,y:428,width:544,state:"selected-focus"})}
  ${label(32,551,"Compact rows move the indicator left and wrap long names. Focus and selection can appear together.",16,colors.muted)}
  ${label(32,598,"Static vector reference · import and rebuild component behavior in the design tool.",14,colors.muted)}
  </g></svg>\n`;
}
if (require.main === module) fs.writeFileSync(path.join(__dirname, "fish-row-sheet.svg"), sheet());
module.exports = { row, sheet };
