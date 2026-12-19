const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const dir=__dirname,root=path.resolve(dir,'../..');
const candidate=path.join(dir,'world_water_cutover'),backup=path.join(dir,'world_water_source_backup_10_6');
const manifest=JSON.parse(fs.readFileSync(path.join(candidate,'manifest.json'),'utf8'));
const hash=b=>crypto.createHash('sha256').update(b).digest('hex');
const read=p=>fs.readFileSync(p);
const src=p=>path.join(root,'src',p);
const dest=p=>path.join(backup,'src',p);
function put(p,bytes){fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,bytes)}
const mode=process.argv[2];
if(mode==='--install'){
 if(fs.existsSync(backup)) throw Error('Backup already exists');
 const records=manifest.files.map(p=>{
  const current=fs.existsSync(src(p))?read(src(p)):null;
  return {path:p,original:current?hash(current):null,installed:hash(read(path.join(candidate,p)))};
 });
 for(const record of records) if(record.original) put(dest(record.path),read(src(record.path)));
 put(path.join(backup,'manifest.json'),JSON.stringify(records,null,2)+'\n');
 try {
  for(const record of records) put(src(record.path),read(path.join(candidate,record.path)));
 } catch(error) {
  for(const record of records) {
   if(record.original) put(src(record.path),read(dest(record.path)));
   else if(fs.existsSync(src(record.path))) fs.unlinkSync(src(record.path));
  }
  throw error;
 }
 console.log('Installed '+records.length+' source files. Backup at '+backup);
} else if(mode==='--resume-install'){
 const records=JSON.parse(fs.readFileSync(path.join(backup,'manifest.json'),'utf8'));
 for(const record of records){
  const current=fs.existsSync(src(record.path))?hash(read(src(record.path))):null;
  if(current!==record.original||hash(read(path.join(candidate,record.path)))!==record.installed)
   throw Error('Original or candidate changed: '+record.path);
 }
 try {
  for(const record of records) put(src(record.path),read(path.join(candidate,record.path)));
 } catch(error) {
  for(const record of records) {
   if(record.original) put(src(record.path),read(dest(record.path)));
   else if(fs.existsSync(src(record.path))) fs.unlinkSync(src(record.path));
  }
  throw error;
 }
 console.log('Installed '+records.length+' verified source files');
} else if(mode==='--restore'){
 const records=JSON.parse(fs.readFileSync(path.join(backup,'manifest.json'),'utf8'));
 for(const record of records){
  if(!fs.existsSync(src(record.path))||hash(read(src(record.path)))!==record.installed)
   throw Error('Source changed since installation: '+record.path);
 }
 for(const record of records){
  if(record.original) put(src(record.path),read(dest(record.path)));
  else fs.unlinkSync(src(record.path));
 }
 console.log('Restored original source files');
} else {
 console.log('Use --install or --restore');
}
