// Trace local CSS custom properties and stylesheet links in the study folder.
const fs = require("node:fs");
const path = require("node:path");
const posix = path.posix;

function localPath(from, url) {
  if (!url || /^(?:[a-z]+:|\/|#)/i.test(url)) return null;
  const resolved = posix.normalize(posix.join(posix.dirname(from), url.split(/[?#]/)[0]));
  return resolved.startsWith("../") ? null : resolved;
}

function analyze(files, token) {
  if (!/^--[\w-]+$/.test(token)) throw new Error("Provide a CSS custom property name.");
  const css = new Map();
  const aliases = new Map();
  for (const [name, source] of Object.entries(files)) {
    if (!name.endsWith(".css")) continue;
    const clean = source.replace(/\/\*[\s\S]*?\*\//g, "");
    const uses = [...clean.matchAll(/var\(\s*(--[\w-]+)/g)].map(m => m[1]);
    const imports = [...clean.matchAll(/@import\s+(?:url\(\s*["']?([^"')\s]+)["']?\s*\)|["']([^"']+)["'])/gi)]
      .map(m => localPath(name, m[1] || m[2])).filter(Boolean);
    for (const declaration of clean.matchAll(/(--[\w-]+)\s*:\s*([^;{}]+)(?:;|(?=}))/g)) {
      for (const ref of declaration[2].matchAll(/var\(\s*(--[\w-]+)/g)) {
        if (!aliases.has(ref[1])) aliases.set(ref[1], new Set());
        aliases.get(ref[1]).add(declaration[1]);
      }
    }
    css.set(name, { uses, imports });
  }
  const affected = new Set([token]);
  for (const name of affected) for (const alias of aliases.get(name) || []) affected.add(alias);
  const styles = [...css].filter(([, entry]) => entry.uses.some(use => affected.has(use))).map(([name]) => name).sort();
  const styleSet = new Set(styles);
  function reaches(name, seen) {
    if (seen.has(name)) return false;
    seen.add(name);
    if (styleSet.has(name)) return true;
    return (css.get(name)?.imports || []).some(child => reaches(child, seen));
  }
  const pages = [];
  for (const [name, source] of Object.entries(files)) {
    if (!name.endsWith(".html")) continue;
    const links = [...source.matchAll(/<link\b[^>]*>/gi)].map(m => m[0]);
    if (links.some(tag => {
      const attr = key => tag.match(new RegExp("\\b" + key + "\\s*=\\s*[\"']([^\"']+)[\"']", "i"))?.[1];
      return attr("rel")?.toLowerCase() === "stylesheet" && reaches(localPath(name, attr("href")), new Set());
    })) pages.push(name);
  }
  return { tokens: [...affected].sort(), styles, pages: pages.sort() };
}

function readStudyFiles(dir, prefix = "") {
  const files = {};
  for (const entry of fs.readdirSync(path.join(dir, prefix), { withFileTypes: true })) {
    const name = posix.join(prefix, entry.name);
    if (entry.isDirectory() && entry.name !== "research") Object.assign(files, readStudyFiles(dir, name));
    else if (entry.isFile() && /\.(css|html)$/.test(name)) files[name] = fs.readFileSync(path.join(dir, name), "utf8");
  }
  return files;
}

if (require.main === module) {
  try {
    const token = process.argv[2];
    const result = analyze(readStudyFiles(path.resolve(__dirname, "..")), token);
    process.stdout.write(JSON.stringify(result, null, 2) + "\n");
  } catch (error) {
    process.stderr.write(error.message + "\n");
    process.exitCode = 1;
  }
}
module.exports = { analyze, readStudyFiles };
