// Temporary Argon staging only. Never point this project at src directly.
const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'../..'),base=path.join(__dirname,'world_expansion_sync_10_7');
const manifest=JSON.parse(fs.readFileSync(path.join(__dirname,'world_expansion_10_7/manifest.json')));
const put=(p,b)=>{fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,b)};
if(process.argv.includes('--publish')){
 for(const {path:p} of manifest.files){
  const group=p.startsWith('ReplicatedStorage/Shared/')?'Shared':'World';
  put(path.join(base,group,path.basename(p)),fs.readFileSync(path.join(root,'src',p)));
 }
} else {
 if(fs.existsSync(base))throw Error('Temporary sync directory already exists');
 for(const [group,p] of [['Shared','ReplicatedStorage/Shared/ZoneMapConfig.luau'],['World','StarterPlayer/StarterPlayerScripts/World/WorldEnvironmentController.luau']]){
  put(path.join(base,group,path.basename(p)),fs.readFileSync(path.join(__dirname,'world_expansion_10_7/original',p)));
 }
 const tree={$className:'DataModel',$keepUnknowns:true,
  ReplicatedStorage:{$className:'ReplicatedStorage',$keepUnknowns:true,Shared:{$path:'Shared',$keepUnknowns:true}},
  StarterPlayer:{$className:'StarterPlayer',$keepUnknowns:true,StarterPlayerScripts:{$className:'StarterPlayerScripts',$keepUnknowns:true,World:{$path:'World',$keepUnknowns:true}}}
 };
 put(path.join(base,'sync.project.json'),JSON.stringify({name:'Horizon Expansion 10.7',tree},null,2)+'\n');
}
