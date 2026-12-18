const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const guide=path.resolve(__dirname,'../../myrobloxgame/docs/06_References/Animation Study Guide.md');
const text=fs.readFileSync(guide,'utf8'),missing=[];
let checked=0;
for(const match of text.matchAll(/\]\(([^)\r\n]+)\)/g)){
  const link=match[1];
  if(/^(?:https?:|mailto:|#)/i.test(link))continue;
  const local=decodeURIComponent(link.split('#')[0]);
  if(!local)continue;
  checked++;
  if(!fs.existsSync(path.resolve(path.dirname(guide),local)))missing.push(link);
}
assert.deepEqual(missing,[],'Missing local guide links');
console.log('Verified '+checked+' local guide links.');
