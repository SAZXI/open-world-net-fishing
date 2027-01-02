import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import zlib from 'node:zlib';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const output = 'tools/workspace_audit.json';
const files = [];
function walk(dir) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (['.git', '__pycache__'].includes(entry.name)) continue;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) walk(full);
    else if (entry.isFile()) {
      const rel = path.relative(root, full).split(path.sep).join('/');
      if (rel !== output) files.push(rel);
    }
  }
}
walk(root);
const known = new Set(files);
const issues = [];
const counts = {};
const hashes = new Map();
const report = (file, kind, detail) => issues.push({ file, kind, detail });
const crcTable = Array.from({length: 256}, (_, n) => {
  for (let k = 0; k < 8; k++) n = (n & 1) ? 0xedb88320 ^ (n >>> 1) : n >>> 1;
  return n >>> 0;
});
function crc32(b) {
  let c = 0xffffffff;
  for (const v of b) c = crcTable[(c ^ v) & 255] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}
function checkPng(b) {
  if (b.subarray(0,8).toString('hex') !== '89504e470d0a1a0a') return 'invalid signature';
  let p = 8, end = false;
  while (p + 12 <= b.length) {
    const n = b.readUInt32BE(p);
    if (p + 12 + n > b.length) return 'truncated chunk';
    const type = b.toString('ascii', p+4, p+8);
    if (crc32(b.subarray(p+4,p+8+n)) !== b.readUInt32BE(p+8+n)) return 'CRC mismatch';
    p += 12+n;
    if (type === 'IEND') { end = true; break; }
  }
  return end ? null : 'missing IEND';
}
for (const rel of files.sort()) {
  const full = path.join(root, rel);
  const ext = path.extname(rel).toLowerCase() || '(none)';
  counts[ext] = (counts[ext] || 0) + 1;
  try {
    const b = fs.readFileSync(full);
    if (b.length > 0) {
      const hash = crypto.createHash('sha256').update(b).digest('hex');
      const group = hashes.get(hash) || [];
      group.push(rel); hashes.set(hash, group);
    }
    if (ext === '.json') {
      const obj = JSON.parse(b.toString('utf8').replace(/^\uFEFF/, ''));
      if (rel.endsWith('_manifest.json') && obj && typeof obj === 'object') {
        for (const row of [...(obj.hero_fish || []), ...(obj.shadow_fish || [])]) {
          if (typeof row.fbx !== 'string') continue;
          const target = path.resolve(path.dirname(full), row.fbx);
          if (!fs.existsSync(target)) report(rel, 'manifest-missing', row.fbx);
          else if (typeof row.fbx_bytes === 'number' && fs.statSync(target).size !== row.fbx_bytes)
            report(rel, 'manifest-size', row.fbx);
        }
      }
    } else if (ext === '.png') {
      const error = checkPng(b); if (error) report(rel, 'png', error);
    } else if (ext === '.wav') {
      if (b.length < 44 || b.toString('ascii',0,4) !== 'RIFF' || b.toString('ascii',8,12) !== 'WAVE' ||
          b.readUInt32LE(4)+8 !== b.length) report(rel, 'wav', 'invalid RIFF header or length');
    } else if (ext === '.jpg' || ext === '.jpeg') {
      if (b.length < 4 || b.readUInt16BE(0) !== 0xffd8 || b.readUInt16BE(b.length-2) !== 0xffd9)
        report(rel, 'jpeg', 'invalid start or end marker');
    } else if (ext === '.glb') {
      if (b.length < 12 || b.toString('ascii',0,4) !== 'glTF' || b.readUInt32LE(4) !== 2 || b.readUInt32LE(8) !== b.length)
        report(rel, 'glb', 'invalid header or length');
    } else if (ext === '.gz' || ext === '.uni') {
      try { zlib.gunzipSync(b); } catch (e) { report(rel, 'gzip', e.message); }
    } else if (ext === '.rbxl') {
      if (b.toString('ascii',0,8) !== '<roblox!') report(rel, 'rbxl', 'invalid binary place header');
    } else if (ext === '.mp4') {
      if (b.length < 12 || b.toString('ascii',4,8) !== 'ftyp') report(rel, 'mp4', 'missing file type box');
    } else if (ext === '.gif') {
      if (!['GIF87a','GIF89a'].includes(b.toString('ascii',0,6)) || b[b.length-1] !== 0x3b)
        report(rel, 'gif', 'invalid header or trailer');
    } else if (ext === '.blend' || ext === '.blend1') {
      if (b.toString('ascii',0,7) !== 'BLENDER' && b.subarray(0,4).toString('hex') !== '28b52ffd')
        report(rel, 'blend', 'unrecognized header');
    } else if (ext === '.fbx') {
      if (!b.toString('ascii',0,23).startsWith('Kaydara FBX Binary') && !b.toString('utf8',0,100).includes('FBX'))
        report(rel, 'fbx', 'unrecognized header');
    } else if (['.mjs','.cjs','.js'].includes(ext) && !process.argv.includes('--skip-js')) {
      const result = spawnSync(process.execPath, ['--check', full], {encoding:'utf8', timeout:15000});
      if (result.status !== 0) report(rel, 'javascript', (result.stderr || result.error?.message || '').slice(0,500));
    } else if (ext === '.md') {
      const s = b.toString('utf8');
      for (const match of s.matchAll(/!?\[[^\]\n]*\]\(([^)\n]+)\)/g)) {
        let dest = match[1].trim().replace(/^<|>$/g,'').split('#')[0];
        if (!dest || /^(https?:|mailto:|data:|rbxassetid:)/i.test(dest)) continue;
        try { dest = decodeURIComponent(dest); } catch { continue; }
        const target = path.resolve(path.dirname(full), dest);
        if (!fs.existsSync(target)) report(rel, 'markdown-link', dest);
      }
    }
  } catch (e) { report(rel, 'read-or-parse', String(e.message)); }
}
const duplicates = [...hashes.values()].filter(g => g.length > 1);
const result = { generatedAt: new Date().toISOString(), filesChecked: files.length, counts, issues, duplicates,
  limits: ['Binary header checks do not establish artistic or runtime quality.', 'Markdown checks cover inline local links only.', 'Luau and Python execution require separate tools.'] };
fs.writeFileSync(path.join(root, output), JSON.stringify(result,null,2)+'\n');
console.log(JSON.stringify({filesChecked: files.length, issues: issues.length, byKind: Object.fromEntries([...new Set(issues.map(i=>i.kind))].map(k=>[k,issues.filter(i=>i.kind===k).length])), duplicateGroups: duplicates.length},null,2));
