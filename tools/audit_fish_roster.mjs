import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const source = fs.readFileSync(path.join(root, 'src/ReplicatedStorage/Shared/FishConfig.luau'), 'utf8');
const roster = fs.readFileSync(path.join(root, 'myrobloxgame/docs/02_Systems/Fish_Roster.md'), 'utf8');
const fish = new Map();
const fishSection = source.split('local Fish: { [string]: FishSpec } = {')[1]?.split(/^\}/m)[0] || '';
for (const match of fishSection.matchAll(/^\t(\w+) = table\.freeze\(\{\r?\n\s*Id = "(\w+)",([\s\S]*?)^\t\}\),/gm)) {
  const body = match[3];
  const field = name => body.match(new RegExp(`\\b${name} = ([^\\r\\n]+)`))?.[1].replace(/,$/, '');
  const string = name => field(name)?.match(/^"([^"]+)"/)?.[1];
  fish.set(match[2], {
    name: string('DisplayName'), rarity: string('Rarity'),
    zones: [...(field('Zones') || '').matchAll(/"([^"]+)"/g)].map(m => m[1]),
    value: Number(field('BaseValue')), min: Number(field('MinWeight')), max: Number(field('MaxWeight')),
    spawn: Number(field('SpawnWeight')), odds: Number(field('BaseOddsDenom')),
  });
}
const findings = [];
const seen = new Set();
let rarity = '';
const tierNames = { 'Double Rare': 'DoubleRare', 'Super Rare': 'SuperRare' };
for (const line of roster.split(/\r?\n/)) {
  const heading = line.match(/^## (.+?) \(\d+\)/);
  if (heading) rarity = tierNames[heading[1]] || heading[1];
  if (!/^\|\s*`\w+`\s*\|/.test(line)) continue;
  const cells = line.split('|').slice(1, -1).map(s => s.trim());
  if (cells.length < 8) continue;
  const clean = s => s.replaceAll('`', '');
  const id = clean(cells[0]);
  if (seen.has(id)) findings.push(`${id}: duplicate documentation row`);
  seen.add(id);
  const actual = fish.get(id);
  if (!actual) { findings.push(`${id}: missing source entry`); continue; }
  const weights = clean(cells[4]).split(/[–—-]/).map(Number);
  const expected = {
    name: cells[1], rarity, zones: [...cells[2].matchAll(/`(\w+)`/g)].map(m => m[1]),
    value: Number(clean(cells[3]).replaceAll(',', '')), min: weights[0], max: weights[1],
    spawn: Number(clean(cells[5])), odds: Number(clean(cells[6]).replace(/^1 in /, '').replaceAll(',', '')),
  };
  for (const key of Object.keys(expected)) {
    if (JSON.stringify(expected[key]) !== JSON.stringify(actual[key])) findings.push(`${id} ${key}: document ${JSON.stringify(expected[key])}, source ${JSON.stringify(actual[key])}`);
  }
}
for (const id of fish.keys()) if (!seen.has(id)) findings.push(`${id}: missing documentation row`);
const migrationSection = source.split('local LegacyIdMigrations:')[1]?.split('})')[0] || '';
const migrations = [...migrationSection.matchAll(/^\s*(\w+) = "(\w+)",/gm)];
for (const [, oldId, newId] of migrations) {
  if (fish.has(oldId)) findings.push(`${oldId}: legacy ID shadows an active fish`);
  if (!fish.has(newId)) findings.push(`${oldId}: migration target ${newId} is missing`);
}
for (const [id, entry] of fish) {
  if (!(entry.min > 0 && entry.max >= entry.min && entry.value > 0 && entry.spawn > 0 && entry.odds >= 1 && entry.zones.length)) {
    findings.push(`${id}: invalid weight, value, spawn weight, odds or zones`);
  }
}
if (!fish.size || !seen.size) findings.push('No fish entries parsed');
console.log(JSON.stringify({ sourceEntries: fish.size, documentedEntries: seen.size, legacyMigrations: migrations.length, findings }, null, 2));
if (findings.length) process.exitCode = 1;
