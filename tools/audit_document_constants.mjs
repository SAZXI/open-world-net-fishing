import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
function walk(dir,ext) {
  return fs.readdirSync(dir,{withFileTypes:true}).flatMap(e=>{
    const p=path.join(dir,e.name);
    return e.isDirectory()?walk(p,ext):e.isFile()&&e.name.endsWith(ext)?[p]:[];
  });
}
const constants=new Map();
for(const file of walk(path.join(root,'src'),'.luau')) {
  const s=fs.readFileSync(file,'utf8');
  for(const m of s.matchAll(/^\s*(?:local\s+)?([A-Z][A-Z0-9_]+)\s*=\s*(-?\d+(?:\.\d+)?)\s*,?\s*(?:--.*)?$/gm)) {
    const list=constants.get(m[1])||[];
    list.push({value:Number(m[2]),file:path.relative(root,file).replaceAll('\\','/')});
    constants.set(m[1],list);
  }
}
const differences=[]; let compared=0;
for(const dir of ['02_Systems','04_Tech']) for(const file of walk(path.join(root,'myrobloxgame/docs',dir),'.md')) {
  const lines=fs.readFileSync(file,'utf8').split(/\r?\n/);
  for(let i=0;i<lines.length;i++) {
    const m=lines[i].match(/^\|\s*`([A-Z][A-Z0-9_]+)`\s*\|\s*`([+-]?\d+(?:\.\d+)?)(?:s| studs(?:\/s)?|×|x)?`[^|]*\|/);
    if(!m) continue;
    const declaredFiles=[...lines[i].split('|')[3].matchAll(/`([\w]+\.luau)`/g)].map(x=>x[1]);
    if(!declaredFiles.length) continue;
    const found=(constants.get(m[1])||[]).filter(x=>declaredFiles.includes(path.basename(x.file)));
    if(!found || new Set(found.map(x=>x.value)).size!==1) continue;
    compared++;
    if(Number(m[2])!==found[0].value) differences.push({note:path.relative(root,file).replaceAll('\\','/'),line:i+1,name:m[1],document:Number(m[2]),source:found[0].value,sourceFile:found[0].file});
  }
}
console.log(JSON.stringify({compared,differences},null,2));
