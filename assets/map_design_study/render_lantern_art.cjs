const fs=require('node:fs'),path=require('node:path'),dir=__dirname;
const revision=process.argv.includes('--revision');
const parts=JSON.parse(fs.readFileSync(path.join(dir,revision?'studio_lantern_revision_readback.json':'studio_lantern_art_readback.json'),'utf8'));
const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0);
const sub=(a,b)=>a.map((v,i)=>v-b[i]);
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const unit=a=>a.map(v=>v/(Math.hypot(...a)||1));
const view=unit([1,.65,-.38]),right=unit([view[2],0,-view[0]]),up=unit(cross(view,right));
const fw=[[0,1,2],[3,5,4],[0,3,4,1],[1,4,5,2],[0,2,5,3]];
const fb=[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]];
const txt=(x,y,s,n=16)=>`<text x="${x}" y="${y}" font-size="${n}" fill="#f5e9cf" font-family="Arial">${s}</text>`;
const center=p=>[0,1,2].map(i=>p.points.reduce((s,v)=>s+v[i],0)/p.points.length);
function panel(items,x,y,w,h,title){
 const project=p=>[dot(p,right),-dot(p,up)];
 const pts=items.flatMap(p=>p.points.map(project));
 const lo=[0,1].map(i=>Math.min(...pts.map(p=>p[i]))),hi=[0,1].map(i=>Math.max(...pts.map(p=>p[i])));
 const scale=Math.min((w-24)/(hi[0]-lo[0]),(h-42)/(hi[1]-lo[1]));
 const ox=x+(w-(hi[0]-lo[0])*scale)/2,oy=y+32+(h-42-(hi[1]-lo[1])*scale)/2;
 const faces=[];
 for(const p of items)for(const f of (p.kind==='WedgePart'?fw:fb)){
  const v=f.map(i=>p.points[i]),normal=unit(cross(sub(v[1],v[0]),sub(v[2],v[0])));
  const shade=.72+.28*Math.abs(dot(normal,unit([-.4,1,-.3])));
  const col='rgb('+p.color.map(c=>Math.round(c*shade)).join(',')+')';
  const q=v.map(a=>{const [u,t]=project(a);return [ox+(u-lo[0])*scale,oy+(t-lo[1])*scale]});
  faces.push({d:v.reduce((s,a)=>s+dot(a,view),0)/v.length,
   svg:`<polygon points="${q.map(a=>a.map(n=>n.toFixed(1)).join(',')).join(' ')}" fill="${col}" stroke="${col}" stroke-width=".35"/>`});
 }
 faces.sort((a,b)=>a.d-b.d);
 return `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="8" fill="#28576a"/>`+
  txt(x+12,y+23,title,17)+faces.map(f=>f.svg).join('');
}
const near=(x,z,r)=>parts.filter(p=>{const c=center(p);return Math.hypot(c[0]-x,c[2]-z)<r});
let s='<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="850"><rect width="1200" height="850" fill="#102735"/>';
s+=txt(24,34,revision?'Lantern Harbor · revised art style':'Lantern Harbor · art pass',24)+txt(24,59,'Orthographic projections of staged Studio parts',15);
s+=panel(parts,20,75,1160,490,'Harbor overview');
s+=panel(near(-650,-1060,32),20,580,375,245,'Lighthouse');
s+=panel(near(-395,-1015,27),410,580,375,245,'Walking arch');
s+=panel(near(-480,-880,32),800,580,380,245,'Market and quay');
s+=txt(24,844,'Projection approximates material appearance and transparency.',13)+'</svg>';
fs.writeFileSync(path.join(dir,revision?'lantern-style-revision.svg':'lantern-art-projection.svg'),s);
