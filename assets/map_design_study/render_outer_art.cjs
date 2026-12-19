const fs=require('node:fs'),path=require('node:path'),dir=__dirname;
const parts=JSON.parse(fs.readFileSync(path.join(dir,'studio_outer_art_readback.json'),'utf8'));
const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0),sub=(a,b)=>a.map((v,i)=>v-b[i]);
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const unit=a=>a.map(v=>v/(Math.hypot(...a)||1));
const fw=[[0,1,2],[3,5,4],[0,3,4,1],[1,4,5,2],[0,2,5,3]];
const fb=[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]];
const txt=(x,y,s,n=16)=>`<text x="${x}" y="${y}" font-size="${n}" font-family="Arial" fill="#f4ead0">${s}</text>`;
const ctr=p=>[0,1,2].map(i=>p.points.reduce((s,v)=>s+v[i],0)/p.points.length);
function above(poly){
 const out=[];
 for(let i=0;i<poly.length;i++){
  const a=poly[i],b=poly[(i+1)%poly.length];
  if(a[1]>=0)out.push(a);
  if((a[1]>=0)!==(b[1]>=0)){const t=-a[1]/(b[1]-a[1]);out.push(a.map((v,j)=>v+(b[j]-v)*t))}
 }return out;
}
function panel(items,x,y,w,h,title,sign){
 const view=unit([sign,.7,-.38]),right=unit([view[2],0,-view[0]]),up=unit(cross(view,right));
 const proj=p=>[dot(p,right),-dot(p,up)];
 const faces=[];
 for(const p of items)for(const f of (p.kind==='WedgePart'?fw:fb)){
  const v=above(f.map(i=>p.points[i]));if(v.length<3)continue;
  const n=unit(cross(sub(v[1],v[0]),sub(v[2],v[0])));
  const shade=.73+.27*Math.abs(dot(n,unit([-.4,1,-.3])));
  faces.push({v,d:v.reduce((s,a)=>s+dot(a,view),0)/v.length,c:'rgb('+p.color.map(k=>Math.round(k*shade)).join(',')+')'});
 }
 if(!faces.length)return '';
 const ps=faces.flatMap(f=>f.v.map(proj));
 const lo=[0,1].map(i=>Math.min(...ps.map(p=>p[i]))),hi=[0,1].map(i=>Math.max(...ps.map(p=>p[i])));
 const scale=Math.min((w-26)/(hi[0]-lo[0]),(h-45)/(hi[1]-lo[1]));
 const ox=x+(w-(hi[0]-lo[0])*scale)/2,oy=y+33+(h-43-(hi[1]-lo[1])*scale)/2;
 let s=`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="8" fill="#28576a"/>`+txt(x+12,y+23,title,17);
 faces.sort((a,b)=>a.d-b.d);
 for(const f of faces){
  const q=f.v.map(p=>{let [u,v]=proj(p);return [ox+(u-lo[0])*scale,oy+(v-lo[1])*scale]});
  s+=`<polygon points="${q.map(a=>a.map(n=>n.toFixed(1)).join(',')).join(' ')}" fill="${f.c}" stroke="${f.c}" stroke-width=".3"/>`;
 }return s;
}
let s='<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="900"><rect width="1200" height="900" fill="#102735"/>';
s+=txt(24,35,'Horizon · outer-region art',24)+txt(24,60,'Studio geometry projections · above-water views',15);
for(const [i,[region,title,x,z,sign]] of [
 ['Driftshore','Driftshore',500,-1580,1],['DeepReef','Deep Rift',-594,-2700,-1],['SunkenReach','Sunken Reach',850,-3680,1]
].entries()){
 const all=parts.filter(p=>p.region===region);
 s+=panel(all,20+i*395,78,380,475,title,sign);
 const near=all.filter(p=>{let c=ctr(p);return Math.hypot(c[0]-x,c[2]-z)<32&&c[1]>0});
 s+=panel(near,20+i*395,565,380,290,title+' · landing',sign);
}
s+=txt(24,883,'Materials and lighting are approximated. Bluewide remains open water.',14)+'</svg>';
fs.writeFileSync(path.join(dir,'outer-art-projection.svg'),s);
