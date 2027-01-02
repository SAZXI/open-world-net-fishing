import { readFileSync, readdirSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import assert from 'node:assert/strict';

const root = join(dirname(fileURLToPath(import.meta.url)), 'renders');
const db = x => x > 0 ? +(20*Math.log10(x)).toFixed(1) : null;
const rows = [];
for (const name of readdirSync(root).filter(n => n.endsWith('.wav'))) {
  const b = readFileSync(join(root, name));
  assert.equal(b.toString('ascii',0,4),'RIFF');
  assert.equal(b.toString('ascii',8,12),'WAVE');
  assert.equal(b.readUInt16LE(20),1);
  assert.equal(b.readUInt16LE(22),1);
  assert.equal(b.readUInt32LE(24),48000);
  assert.equal(b.readUInt16LE(34),16);
  assert.equal(b.readUInt32LE(40),b.length-44);
  let peak=0, sum=0, count=0, clipped=0;
  for(let i=44;i<b.length;i+=2){
    const x=b.readInt16LE(i)/32768;
    peak=Math.max(peak,Math.abs(x));sum+=x*x;count++;
    if(Math.abs(x)>=0.999)clipped++;
  }
  assert(peak>0, name+' is silent');
  assert.equal(clipped,0,name+' clips');
  rows.push({name,seconds:+(count/48000).toFixed(3),peakDbFS:db(peak),
    rmsDbFS:db(Math.sqrt(sum/count)),
    boundaryStep:+(Math.abs(b.readInt16LE(44)-b.readInt16LE(b.length-2))/32768).toFixed(5)});
}
assert(rows.length>=12,'Missing study renders');
console.table(rows);
