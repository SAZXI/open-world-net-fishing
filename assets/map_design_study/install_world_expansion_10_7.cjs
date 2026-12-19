const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const dir=__dirname,root=path.resolve(dir,'../..'),base=path.join(dir,'world_expansion_10_7');
const manifest=JSON.parse(fs.readFileSync(path.join(base,'manifest.json'),'utf8'));
const hash=b=>crypto.createHash('sha256').update(b).digest('hex');
const mode=process.argv[2];
if(!['--install','--restore'].includes(mode)) throw Error('Choose --install or --restore');
const pending=[];
for(const r of manifest.files){
 const target=path.join(root,'src',r.path);
 const expected=mode==='--install'?r.original:r.expanded;
 const next=mode==='--install'?r.expanded:r.original;
 const bytes=fs.readFileSync(path.join(base,mode==='--install'?'src':'original',r.path));
 if(hash(fs.readFileSync(target))!==expected||hash(bytes)!==next) throw Error('Source changed: '+r.path);
 pending.push([target,bytes]);
}
for(const [target,bytes] of pending) fs.writeFileSync(target,bytes);
console.log(mode+' '+pending.length+' sources');
