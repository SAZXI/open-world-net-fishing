import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const tree=JSON.parse(fs.readFileSync(path.join(root,'sourcemap.json'),'utf8').replace(/^\uFEFF/,''));
function digest(text) {
  const bytes=Buffer.from(text.replace(/^\uFEFF/,'').replace(/\r\n/g,'\n'),'utf8');
  let h=0;
  for (const byte of bytes) h=(h*131+byte)%2147483647;
  return h;
}
const rows=[];
function visit(node,parents) {
  const parts=[...parents,node.name];
  for(const f of node.filePaths || []) if(f.endsWith('.luau')) {
    const file=path.join(root,f.replaceAll('\\','/'));
    rows.push({path:parts.slice(1),file:f.replaceAll('\\','/'),hash:digest(fs.readFileSync(file,'utf8'))});
  }
  for(const child of node.children || []) visit(child,parts);
}
visit(tree,[]);
console.log(JSON.stringify(rows));
