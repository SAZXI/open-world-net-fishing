const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'../..'),dir=path.join(__dirname,'market_host_sync_10_9');
if(fs.existsSync(dir))throw Error('Staging directory exists');
const files=[
 ['Shared','ReplicatedStorage/Shared/IslandShopConfig.luau'],
 ['ServerEconomy','ServerScriptService/Economy/EconomyService.luau'],
 ['ClientEconomy','StarterPlayer/StarterPlayerScripts/Economy/EconomyUiController.luau']
];
for(const [group,file] of files){
 fs.mkdirSync(path.join(dir,group),{recursive:true});
 const source=fs.readFileSync(path.join(root,'src',file),'utf8');
 const marker=group==='Shared'?'GetMarketTitle':group==='ServerEconomy'?'GetMarketTitle':'contentTop';
 if(!source.includes(marker))throw Error('Missing source change '+file);
 fs.writeFileSync(path.join(dir,group,path.basename(file)),source);
}
const tree={$className:'DataModel',$keepUnknowns:true,
 ReplicatedStorage:{$className:'ReplicatedStorage',$keepUnknowns:true,Shared:{$path:'Shared',$keepUnknowns:true}},
 ServerScriptService:{$className:'ServerScriptService',$keepUnknowns:true,Economy:{$path:'ServerEconomy',$keepUnknowns:true}},
 StarterPlayer:{$className:'StarterPlayer',$keepUnknowns:true,StarterPlayerScripts:{$className:'StarterPlayerScripts',$keepUnknowns:true,Economy:{$path:'ClientEconomy',$keepUnknowns:true}}}
};
fs.writeFileSync(path.join(dir,'sync.project.json'),JSON.stringify({name:'Horizon Market Host 10.9',tree},null,2)+'\n');
