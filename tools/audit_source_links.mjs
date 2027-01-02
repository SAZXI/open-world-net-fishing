import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
function walk(dir, ext) {
  return fs.readdirSync(dir,{withFileTypes:true}).flatMap(e => {
    const p=path.join(dir,e.name);
    return e.isDirectory() ? walk(p,ext) : e.isFile() && e.name.endsWith(ext) ? [p] : [];
  });
}
const contracts=fs.readFileSync(path.join(root,'myrobloxgame/docs/04_Tech/RemoteEvent Contracts.md'),'utf8');
const server=walk(path.join(root,'src/ServerScriptService'),'.luau').map(p=>fs.readFileSync(p,'utf8')).join('\n');
const remotes=[...new Set([...server.matchAll(/ensureRemoteEvent\([^\n]*?\.REMOTE_NAMES\.(\w+)/g)].map(m=>m[1]))].sort();
const missingRemoteNames=remotes.filter(name=>!contracts.includes('`'+name+'`'));
const missingSourcePaths=[];
for (const file of walk(path.join(root,'myrobloxgame'),'.md')) {
  const content=fs.readFileSync(file,'utf8');
  for (const m of content.matchAll(/`((?:src|assets)\/[\w ./-]+\.(?:luau|py|json|fbx|blend))`/g)) {
    if (!fs.existsSync(path.join(root,m[1]))) missingSourcePaths.push({note:path.relative(root,file).replaceAll('\\','/'),path:m[1]});
  }
}
console.log(JSON.stringify({remoteNames:remotes.length,missingRemoteNames,missingSourcePaths},null,2));
