const fs=require('node:fs'),path=require('node:path');
const base=path.join(__dirname,'world_expansion_10_7');
const file='ReplicatedStorage/Shared/ZoneMapConfig.luau';
function polygons(folder){
 const src=fs.readFileSync(path.join(base,folder,file),'utf8');
 const section=src.split('local LAND_CUTOUTS:')[1].split('local function pointInPolygon')[0];
 const polys={};
 for(const line of section.split(/\r?\n/)){
  const id=line.match(/Id = "(\w+Land)"/)?.[1];
  if(id)polys[id]=[...line.matchAll(/pt\((-?[\d.]+),\s*(-?[\d.]+)\)/g)].map(m=>[+m[1],+m[2]]);
 }
 return polys;
}
function pointSegment(p,a,b){
 const x=b[0]-a[0],z=b[1]-a[1],d=x*x+z*z;
 const t=d?Math.max(0,Math.min(1,((p[0]-a[0])*x+(p[1]-a[1])*z)/d)):0;
 return Math.hypot(p[0]-a[0]-t*x,p[1]-a[1]-t*z);
}
function gap(a,b){
 let min=Infinity;
 for(const [p,q] of [[a,b],[b,a]]) for(const v of p) for(let i=0;i<q.length;i++)
  min=Math.min(min,pointSegment(v,q[i],q[(i+1)%q.length]));
 return +min.toFixed(1);
}
const original=polygons('original'),expanded=polygons('src'),ids=Object.keys(original),gaps=[];
for(let i=0;i<ids.length;i++)for(let j=i+1;j<ids.length;j++){
 const a=ids[i],b=ids[j];gaps.push({pair:a+'–'+b,before:gap(original[a],original[b]),after:gap(expanded[a],expanded[b])});
}
const report={scope:'Minimum distances between authored land exclusion polygons in studs',gaps};
fs.writeFileSync(path.join(base,'spatial_audit.json'),JSON.stringify(report,null,2)+'\n');
console.log(JSON.stringify(report));
