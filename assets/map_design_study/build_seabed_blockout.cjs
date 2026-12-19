const fs=require('node:fs'),path=require('node:path');
const {zones,bounds,islands}=require('./build_redesign_blueprint.cjs');
const {polyDist,segDist,smooth}=require('./build_seabed_proposal.cjs');
const {coast:sunny}=require('./build_sunny_spatial_proposal.cjs');
const {coast:harbor}=require('./build_lantern_harbor_proposal.cjs');
const {regions}=require('./build_outer_regions_proposal.cjs');
const coasts=[sunny,harbor,...regions.slice(0,2).map(r=>r.coast.map(([x,z])=>[x+r.center[0],z+r.center[1]]))];
const depths={Sunny:-12,Harbor:-20,Driftshore:-30,Bluewide:-45,Deep:-65,Sunken:-90};
function height(x,z){
 let sum=0,wSum=0;
 for(const zone of zones){const d=polyDist([x,z],zone.poly),w=Math.exp(-.5*(d/180)**2);sum+=w*depths[zone.name];wSum+=w}
 let y=sum/wSum+2.8*Math.sin(x*.009+Math.sin(z*.005))*Math.cos(z*.008)+1.4*Math.sin(x*.025+z*.017);
 for(let i=0;i<coasts.length;i++){
  const d=polyDist([x,z],coasts[i]),w=1-smooth(d/130);
  const channel=i===3?smooth((Math.hypot((x+540)/80,(z+2700)/70)-.25)/.55):1;
  y+=(Math.max(y,-5-d*.12)-y)*w*channel;
 }
 const r=Math.hypot((x-800)/1.1,(z+3750)/.94);
 const apron=1-smooth((r-80)/125);
 y+=(Math.max(y,-78-Math.max(0,r-100)*.13)-y)*apron;
 y-=13*Math.exp(-.5*(segDist([x,z],[200,-1490],[80,-1900])/70)**2);
 y-=18*Math.exp(-.5*(segDist([x,z],[-540,-2700],[-160,-2700])/60)**2);
 return Math.min(-4,y);
}
// Refine cells near islands. Edge midpoints on coarse neighbors use linear interpolation.
const nx=20,nz=24,step=200,refined=Array.from({length:nz},(_,j)=>Array.from({length:nx},(_,i)=>{
 const x=bounds.minX+(i+.5)*step,z=bounds.minZ+(j+.5)*step;
 return islands.some(o=>Math.abs(x-o.x)<o.rx+200&&Math.abs(z-o.z)<o.rz+200);
}));
const triangles=[];
const point=(x,z)=>[x,height(x,z),z];
function add(a,b,c){const y=(a[1]+b[1]+c[1])/3;
 const color=y> -16?[163,151,110]:y> -35?[125,133,108]:y> -60?[98,116,117]:[78,100,111];
 triangles.push({points:[a,b,c],color});
}
for(let j=0;j<nz;j++)for(let i=0;i<nx;i++){
 const x=bounds.minX+i*step,z=bounds.minZ+j*step;
 if(!refined[j][i]){
  const a=point(x,z),b=point(x+step,z),c=point(x+step,z+step),d=point(x,z+step);
  add(a,b,c);add(a,c,d);continue;
 }
 const g=Array.from({length:3},(_,v)=>Array.from({length:3},(_,u)=>point(x+u*100,z+v*100)));
 function mid(a,b){return a.map((v,k)=>(v+b[k])/2)}
 if(!refined[j-1]?.[i]&&j>0)g[0][1]=mid(g[0][0],g[0][2]);
 if(!refined[j+1]?.[i]&&j<nz-1)g[2][1]=mid(g[2][0],g[2][2]);
 if(!refined[j]?.[i-1]&&i>0)g[1][0]=mid(g[0][0],g[2][0]);
 if(!refined[j]?.[i+1]&&i<nx-1)g[1][2]=mid(g[0][2],g[2][2]);
 for(let v=0;v<2;v++)for(let u=0;u<2;u++){
  const a=g[v][u],b=g[v][u+1],c=g[v+1][u+1],d=g[v+1][u];
  add(a,b,c);add(a,c,d);
 }
}
fs.writeFileSync(path.join(__dirname,'studio_seabed_manifest.json'),JSON.stringify(triangles));
console.log(triangles.length+' seabed triangles');
