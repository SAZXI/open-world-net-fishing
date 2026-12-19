const fs=require('node:fs'),path=require('node:path');
const m=JSON.parse(fs.readFileSync(path.join(__dirname,'studio_outer_blockout_manifest.json'),'utf8'));
const ux=50/Math.hypot(50,70),uz=70/Math.hypot(50,70);
const local=([x,y,z])=>[(x-800)*ux+(z+3750)*uz,-(x-800)*uz+(z+3750)*ux,y];
const world=([u,v,y])=>[800+u*ux-v*uz,y,-3750+u*uz+v*ux];
const section=[[-12,2.8],[-12,12],[-7,18],[5,18],[12,12],[12,2.8]];
const planes=[p=>18-local(p)[0],p=>local(p)[0]-90];
for(let i=0;i<section.length;i++){
 const [v,y]=section[i],[w,z]=section[(i+1)%section.length];
 planes.push(p=>{const [,a,b]=local(p);return (w-v)*(b-y)-(z-y)*(a-v)});
}
function split(poly,dist){
 const inside=[],outside=[];
 for(let i=0;i<poly.length;i++){
  const a=poly[i],b=poly[(i+1)%poly.length],da=dist(a),db=dist(b);
  if(da<=1e-7)inside.push(a);if(da>=-1e-7)outside.push(a);
  if((da< -1e-7&&db>1e-7)||(da>1e-7&&db< -1e-7)){
   const t=da/(da-db),q=a.map((v,k)=>v+(b[k]-v)*t);inside.push(q);outside.push(q)
  }
 }
 return [inside,outside];
}
const changed=[],replacement=[];
const area=(a,b,c)=>Math.hypot(...[(b[1]-a[1])*(c[2]-a[2])-(b[2]-a[2])*(c[1]-a[1]),(b[2]-a[2])*(c[0]-a[0])-(b[0]-a[0])*(c[2]-a[2]),(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])]);
for(const t of m.triangles.filter(t=>/^SunkenReach_(Column|Spur)/.test(t.name))){
 let inside=t.points,out=[];
 for(const plane of planes){const [a,b]=split(inside,plane);if(b.length>=3)out.push(b);inside=a;if(inside.length<3)break}
 if(inside.length<3)continue;
 let removed=0;for(let i=1;i<inside.length-1;i++)removed+=area(inside[0],inside[i],inside[i+1]);
 if(removed<.01)continue;
 changed.push(t.name);
 let n=0;
 for(const p of out)for(let i=1;i<p.length-1;i++)if(area(p[0],p[i],p[i+1])>.01)
  replacement.push({name:t.name+'_Cut'+n++,points:[p[0],p[i],p[i+1]],color:t.color});
}
// Locate the visible rock surface along the entrance axis at each arch edge.
const rock=m.triangles.filter(t=>/^SunkenReach_(Column|Spur)/.test(t.name));
function front(v,y){
 let best=-Infinity;
 for(const t of rock){
  const [a,b,c]=t.points.map(local),d=(b[2]-c[2])*(a[1]-c[1])+(c[1]-b[1])*(a[2]-c[2]);
  if(Math.abs(d)<1e-8)continue;
  const u=((b[2]-c[2])*(v-c[1])+(c[1]-b[1])*(y-c[2]))/d;
  const q=((c[2]-a[2])*(v-c[1])+(a[1]-c[1])*(y-c[2]))/d;
  if(u>=-1e-6&&q>=-1e-6&&u+q<=1.000001){
   const x=u*a[0]+q*b[0]+(1-u-q)*c[0];if(x<95)best=Math.max(best,x);
  }
 }
 return Number.isFinite(best)?Math.max(32,Math.min(85,best+.2)):55;
}
const lining=[],palette=[[82,102,110],[94,113,118],[106,123,124]];
function tri(n,a,b,c,col){if(area(a,b,c)>.01)lining.push({name:n,points:[a,b,c],color:col})}
const rim=section.map(([v,y])=>[front(v,y),v,y]);
for(let i=0;i<section.length-1;i++){
 const [v,y]=section[i],[w,z]=section[i+1];
 const a=world([18,v,y]),b=world([18,w,z]),c=world(rim[i+1]),d=world(rim[i]);
 tri('CaveWall_'+i+'a',a,b,c,palette[i%3]);tri('CaveWall_'+i+'b',a,c,d,palette[(i+1)%3]);
}
for(let i=1;i<section.length-1;i++)tri('CaveBack_'+i,world([18,...section[0]]),world([18,...section[i]]),world([18,...section[i+1]]),palette[0]);
fs.writeFileSync(path.join(__dirname,'pillar_cave_manifest.json'),JSON.stringify({changed,replacement,lining,ux,uz,rim}));
console.log({changed:changed.length,replacement:replacement.length,lining:lining.length,rim});
