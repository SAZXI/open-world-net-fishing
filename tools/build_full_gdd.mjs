import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const vault = path.join(root, 'myrobloxgame');
function collect(dir) {
  return fs.readdirSync(dir, {withFileTypes:true}).flatMap(e => {
    const p = path.join(dir,e.name);
    return e.isDirectory() ? collect(p) : e.isFile() && e.name.endsWith('.md') ? [p] : [];
  });
}
const files = collect(vault).sort((a,b) => {
  const rank = p => p === path.join(vault,'00_Home.md') ? 0 : p === path.join(vault,'AGENTS.md') ? 1 : 2;
  return rank(a)-rank(b) || a.localeCompare(b,'en');
});
const relative = p => path.relative(root,p).split(path.sep).join('/');
const out = [
  '# Fishnett — Full Compiled GDD',
  '> Generated from the Obsidian vault by `node tools/build_full_gdd.mjs`. Individual note statuses remain authoritative. Start with Current Build and Next Steps.',
  `## Table of Contents (${files.length} Files)`,
  files.map((p,i) => `${i+1}. \`${relative(p)}\``).join('\n'),
];
for (const file of files) {
  const content = fs.readFileSync(file,'utf8').replace(/^\uFEFF/,'').replace(/\r\n/g,'\n')
    .replace(/(!?\[[^\]\n]*\]\()([^)\n]+)(\))/g, (whole, start, dest, end) => {
      if (/^(?:[a-z]+:|#|\/)/i.test(dest)) return whole;
      const [target, ...fragment] = dest.split('#');
      let decoded;
      try { decoded = decodeURIComponent(target); } catch { return whole; }
      const resolved = path.resolve(path.dirname(file), decoded);
      if (!fs.existsSync(resolved)) return whole;
      const rel = relative(resolved).replace(/ /g,'%20');
      return start + rel + (fragment.length ? '#' + fragment.join('#') : '') + end;
    });
  out.push('---\n\n<!-- SOURCE: ' + relative(file) + ' -->\n\n' + content.trimEnd());
}
fs.writeFileSync(path.join(root,'FULL_GDD.md'), out.join('\n\n')+'\n');
console.log('Compiled ' + files.length + ' Markdown notes');
