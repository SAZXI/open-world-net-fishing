const fs=require('node:fs'),path=require('node:path');
const data=JSON.parse(fs.readFileSync(path.join(__dirname,'studio_sunny_blockout_readback.json'),'utf8'));
const esc=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;');
const color=(c,k=1)=>'rgb('+c.map(v=>Math.max(0,Math.min(255,Math.round(v*k)))).join(',')+')';
function hull(points){
 const p=[...new Map(points.map(q=>[q.join(','),q])).values()].sort((a,b)=>a[0]-b[0]||a[1]-b[1]);
 const cross=(a,b,c)=>(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);
 const half=a=>{const h=[];for(const q of a){while(h.length>1&&cross(h.at(-2),h.at(-1),q)<=0)h.pop();h.push(q)}return h};
 return [...half(p).slice(0,-1),...half(p.slice().reverse()).slice(0,-1)];
}
const poly=(p,c)=>'<polygon points="'+p.map(q=>q.map(v=>v.toFixed(2)).join(',')).join(' ')+'" fill="'+c+'"/>';
const label=(x,y,s,n=15)=>`<text x="${x}" y="${y}" fill="#f8edcf" font-size="${n}" text-anchor="middle" font-family="Arial,sans-serif">${esc(s)}</text>`;
const xy=([x,,z])=>[70+(x+400),100+(z+620)];
let svg='<svg xmlns="http://www.w3.org/2000/svg" width="1400" height="840"><rect width="1400" height="840" fill="#246b80"/>';
svg+=label(700,32,'Sunny Island · Studio geometry readback',24)+label(700,57,'Top view · staged blockout · north up',15);
const sorted=data.slice().sort((a,b)=>Math.max(...a.points.map(p=>p[1]))-Math.max(...b.points.map(p=>p[1])));
for(const p of sorted){const h=hull(p.points.map(xy));if(h.length>=3)svg+=poly(h,color(p.color))}
for(const p of data.filter(p=>/_Pad$/.test(p.name))){const x=p.points.reduce((s,v)=>s+v[0],0)/p.points.length,z=p.points.reduce((s,v)=>s+v[2],0)/p.points.length;const [u,v]=xy([x,0,z]);svg+=label(u,v+4,p.name.slice(5,7),13)}
for(const [x,z,s] of [[300,-340,'Spawn'],[300,-555,'Fishing pier'],[480,-535,'Boat dock'],[360,-420,'Shop'],[258,-315,'Board']]){
 const [u,v]=xy([x,0,z]);svg+=label(u,v-12,s,13);
}
svg+=label(700,815,'Source: actual staged part positions and sizes · temporary Studio geometry',15)+'</svg>';
fs.writeFileSync(path.join(__dirname,'studio-sunny-top-readback.svg'),svg);

// Project actual part faces from a camera near the spawn, looking north.
const facesW=[[0,1,2],[3,5,4],[0,3,4,1],[1,4,5,2],[0,2,5,3]];
const facesB=[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]];
const camera=[300,8.5,-330], near=5, focal=600;
const depth=p=>camera[2]-p[2];
function clip(poly){
 const out=[];
 for(let i=0;i<poly.length;i++){
  const a=poly[i],b=poly[(i+1)%poly.length],da=depth(a),db=depth(b);
  if(da>=near)out.push(a);
  if((da>=near)!==(db>=near)){const t=(near-da)/(db-da);out.push(a.map((v,j)=>v+(b[j]-v)*t))}
 }
 return out;
}
const project=p=>[600+(p[0]-camera[0])*focal/depth(p),250+(camera[1]-p[1])*focal/depth(p)];
const all=[];
for(const p of data)for(const f of (p.kind==='WedgePart'?facesW:facesB)){
 const pts=clip(f.map(i=>p.points[i]));if(pts.length<3)continue;
 const projected=pts.map(project);
 if(projected.every(q=>q[0]<0)||projected.every(q=>q[0]>1200)||projected.every(q=>q[1]>630))continue;
 const a=pts[0],b=pts[1],c=pts[2],u=b.map((v,i)=>v-a[i]),v=c.map((v,i)=>v-a[i]);
 const n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]];
 const k=.75+.25*Math.abs(n[1])/(Math.hypot(...n)||1);
 all.push({d:pts.reduce((s,q)=>s+depth(q),0)/pts.length,svg:poly(projected,color(p.color,k))});
}
all.sort((a,b)=>b.d-a.d);
let view='<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="670"><defs><linearGradient id="sky" x2="0" y2="1"><stop stop-color="#72b7ce"/><stop offset="1" stop-color="#b7d8d6"/></linearGradient><clipPath id="frame"><rect width="1200" height="630"/></clipPath></defs><rect width="1200" height="630" fill="url(#sky)"/><rect y="250" width="1200" height="380" fill="#347f94"/><g clip-path="url(#frame)">';
view+=all.map(p=>p.svg).join('')+'</g><rect y="630" width="1200" height="40" fill="#163642"/>'+label(600,655,'Illustrative spawn view · projected from staged Studio geometry',16)+'</svg>';
fs.writeFileSync(path.join(__dirname,'studio-sunny-spawn-projection.svg'),view);
