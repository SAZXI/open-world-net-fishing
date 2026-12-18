const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const referenceDir = path.resolve(__dirname, "../../../myrobloxgame/docs/06_References");

test("linked learning documents and local heading links resolve", () => {
  const pending = ["UI and UX Design Learning Guide.md", "UI UX Study Curriculum.md"]
    .map(name => path.join(referenceDir, name));
  const seen = new Set(), issues = [];
  while (pending.length) {
    const file = pending.pop();
    if (seen.has(file)) continue;
    seen.add(file);
    const text = fs.readFileSync(file, "utf8");
    for (const match of text.matchAll(/!?\[[^\]]*\]\(([^)]+)\)/g)) {
      const target = match[1];
      if (/^(https?:|mailto:|#)/i.test(target)) continue;
      let destination;
      try { destination = path.resolve(path.dirname(file), decodeURIComponent(target.split("#")[0])); }
      catch { issues.push(`${file}: invalid URL ${target}`); continue; }
      if (!fs.existsSync(destination)) { issues.push(`${file}: missing ${target}`); continue; }
      if (destination.startsWith(referenceDir + path.sep) && destination.endsWith(".md")) pending.push(destination);
    }
    const headings = new Set([...text.matchAll(/^#{1,6} (.+)$/gm)].map(match => match[1].trim()));
    for (const match of text.matchAll(/\[\[#([^\]]+)\]\]/g)) {
      let heading = match[1].split("|")[0];
      if (heading.endsWith(String.fromCharCode(92))) heading = heading.slice(0, -1);
      if (!headings.has(heading.trim())) issues.push(`${file}: missing heading ${heading}`);
    }
  }
  assert.ok(seen.size > 2);
  assert.deepEqual(issues, []);
});
