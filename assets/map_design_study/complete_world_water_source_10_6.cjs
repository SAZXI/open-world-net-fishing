const fs=require('node:fs'), path=require('node:path'), crypto=require('node:crypto');
const root=path.resolve(__dirname,'../..');
const records=JSON.parse(fs.readFileSync(path.join(__dirname,'world_water_source_backup_10_6/manifest.json')));
const hash=b=>crypto.createHash('sha256').update(b).digest('hex');
const pending=[];
for(const r of records){
  const target=path.join(root,'src',r.path);
  if(fs.existsSync(target)){
    if(hash(fs.readFileSync(target))!==r.installed) throw Error('Unexpected source '+r.path);
  } else {
    if(r.original!==null) throw Error('Missing original source '+r.path);
    const bytes=fs.readFileSync(path.join(__dirname,'world_water_cutover',r.path));
    if(hash(bytes)!==r.installed) throw Error('Candidate changed '+r.path);
    pending.push({target,bytes});
  }
}
for(const {target,bytes} of pending){
  fs.mkdirSync(path.dirname(target),{recursive:true});
  fs.writeFileSync(target,bytes,{flag:'wx'});
}
console.log('Restored '+pending.length+' verified new source files');
