// Limited source review for teaching. This is not an accessibility conformance checker.
const fs = require("node:fs");
const path = require("node:path");

function attributes(source) {
  const result = {};
  for (const m of source.matchAll(/([^\s=/>]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+)))?/g)) {
    result[m[1].toLowerCase()] = m[2] ?? m[3] ?? m[4] ?? "";
  }
  return result;
}
function review(html) {
  const source = html.replace(/<!--[\s\S]*?-->|<(script|style)\b[^>]*>[\s\S]*?<\/\1\s*>/gi, "");
  const tags = [...source.matchAll(/<([a-z][\w-]*)\b([^>]*)>/gi)].map(m => ({
    tag: m[1].toLowerCase(), attrs: attributes(m[2]), start: m.index, end: m.index + m[0].length,
  }));
  const issues = [], ids = new Map();
  for (const t of tags) {
    if (t.attrs.id) {
      if (ids.has(t.attrs.id)) issues.push(`Duplicate id: ${t.attrs.id}`);
      ids.set(t.attrs.id, t);
    }
  }
  function textInside(t) {
    const end = source.toLowerCase().indexOf(`</${t.tag}`, t.end);
    return end < 0 ? "" : source.slice(t.end, end).replace(/<[^>]*>/g, " ").trim();
  }
  const labels = tags.filter(t => t.tag === "label");
  for (const t of tags) {
    const a = t.attrs;
    for (const attr of ["aria-labelledby", "aria-describedby", "aria-controls"]) {
      for (const id of (a[attr] || "").split(/\s+/).filter(Boolean)) {
        if (!ids.has(id)) issues.push(`${t.tag}: ${attr} references missing ${id}`);
      }
    }
    if (!["input", "select", "textarea", "button"].includes(t.tag) || a.type === "hidden") continue;
    const named = Boolean(a["aria-label"]?.trim() || a["aria-labelledby"]?.trim() || a.title?.trim());
    const labeled = labels.some(label => {
      const end = source.toLowerCase().indexOf("</label", label.end);
      return textInside(label) && ((a.id && label.attrs.for === a.id) || (t.start >= label.end && t.start < end));
    });
    const buttonText = t.tag === "button" && Boolean(textInside(t) || /<img\b[^>]*\balt\s*=\s*["'][^"']+/i.test(source.slice(t.end, source.indexOf("</button", t.end))));
    const inputText = t.tag === "input" && ["submit", "reset", "button"].includes(a.type) && Boolean(a.value);
    if (!named && !labeled && !buttonText && !inputText) issues.push(`Possible unnamed ${t.tag}${a.id ? " #" + a.id : ""}`);
  }
  return issues;
}
if (require.main === module) {
  const dir = path.resolve(__dirname, "..");
  let count = 0;
  for (const file of fs.readdirSync(dir).filter(f => f.endsWith(".html"))) {
    const issues = review(fs.readFileSync(path.join(dir, file), "utf8"));
    for (const issue of issues) { console.log(`${file}: ${issue}`); count++; }
  }
  console.log(`${count} source findings. Review rendered behavior separately.`);
  if (count) process.exitCode = 1;
}
module.exports = { review };
