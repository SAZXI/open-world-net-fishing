const fs=require('node:fs'),path=require('node:path');
const dir=path.join(__dirname,'world_expansion_10_7');
const data={};
for(const [key,folder] of [['before','original'],['after','src']]){
 const src=fs.readFileSync(path.join(dir,folder,'ReplicatedStorage/Shared/ZoneMapConfig.luau'),'utf8');
 const section=src.split('local LAND_CUTOUTS:')[1].split('local function pointInPolygon')[0];
 data[key]={};
 for(const line of section.split(/\r?\n/)){
  const id=line.match(/Id = "(\w+Land)"/)?.[1];
  if(id)data[key][id]=[...line.matchAll(/pt\((-?[\d.]+),\s*(-?[\d.]+)\)/g)].map(m=>[+m[1],+m[2]]);
 }
}
fs.writeFileSync(path.join(dir,'comparison_data.json'),JSON.stringify(data));
