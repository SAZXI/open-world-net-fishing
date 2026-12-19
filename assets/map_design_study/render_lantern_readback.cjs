const fs=require('node:fs'),path=require('node:path');
const data=JSON.parse(fs.readFileSync(path.join(__dirname,'studio_lantern_blockout_readback.json'),'utf8'));
const color=(c,k=1)=>'rgb('+c.map(v=>Math.max(0,Math.min(255,Math.round(v*k)))).join(',')+')';
const poly=(p,c)=>'<polygon points="'+p.map(q=>q.map(v=>v.toFixed(2)).join(',')).join(' ')+'" fill="'+c+'"/>';
const label=(x,y,s,n=15)=>`<text x="${x}" y="${y}" fill="#f8edcf" font-size="${n}" text-anchor="middle" font-family="Arial,sans-serif">${s}</text>`;
function hull(points){
 const p=[...new Map(points.map(q=>[q.join(','),q])).values()].sort((a,b)=>a[0]-b[0]||a[1]-b[1]);
 const cross=(a,b,c)=>(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);
 const half=a=>{const h=[];for(const q of a){while(h.length>1&&cross(h.at(-2),h.at(-1),q)<=0)h.pop();h.push(q)}return h};
 return [...half(p).slice(0,-1),...half(p.slice().reverse()).slice(0,-1)];
}
const xy=([x,,z])=>[65+(x+800)*1.65,105+(z+1140)*1.65];
let top='<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="830"><rect width="1200" height="830" fill="#246b80"/>';
top+=label(600,34,'Lantern Harbor · Studio geometry readback',24)+label(600,59,'Top view · north up',15);
const sorted=data.slice().sort((a,b)=>Math.max(...a.points.map(p=>p[1]))-Math.max(...b.points.map(p=>p[1])));
for(const p of sorted){const h=hull(p.points.map(xy));if(h.length>=3)top+=poly(h,color(p.color))}
for(const [x,z,s] of [[-650,-1060,'Lighthouse'],[-395,-1015,'Arch'],[-480,-880,'Shop'],[-450,-898,'Quay'],[-376,-900,'Dock'],[-200,-930,'W2']]){
 const [u,v]=xy([x,0,z]);top+=label(u,v-16,s,14);
}
top+=label(600,808,'Source: staged Studio part vertices · temporary blockout',15)+'</svg>';
fs.writeFileSync(path.join(__dirname,'studio-lantern-top-readback.svg'),top);
const fw=[[0,1,2],[3,5,4],[0,3,4,1],[1,4,5,2],[0,2,5,3]];
const fb=[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]];
const cam=[-200,9,-930],near=5,focal=600,depth=p=>cam[0]-p[0];
function clip(poly){const out=[];for(let i=0;i<poly.length;i++){
 const a=poly[i],b=poly[(i+1)%poly.length],da=depth(a),db=depth(b);
 if(da>=near)out.push(a);
 if((da>=near)!==(db>=near)){const t=(near-da)/(db-da);out.push(a.map((v,j)=>v+(b[j]-v)*t))}
}return out}
const project=p=>[600-(p[2]-cam[2])*focal/depth(p),250+(cam[1]-p[1])*focal/depth(p)];
const faces=[];
for(const p of data)for(const f of (p.kind==='WedgePart'?fw:fb)){
 const pts=clip(f.map(i=>p.points[i]));if(pts.length<3)continue;
 const q=pts.map(project);if(q.every(v=>v[0]<0)||q.every(v=>v[0]>1200)||q.every(v=>v[1]>630))continue;
 const a=pts[0],u=pts[1].map((v,i)=>v-a[i]),v=pts[2].map((v,i)=>v-a[i]);
 const n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]];
 const k=.75+.25*Math.abs(n[1])/(Math.hypot(...n)||1);
 faces.push({d:pts.reduce((s,q)=>s+depth(q),0)/pts.length,svg:poly(q,color(p.color,k))});
}
faces.sort((a,b)=>b.d-a.d);
let view='<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="670"><rect width="1200" height="630" fill="#85bdce"/><rect y="250" width="1200" height="380" fill="#347f94"/><defs><clipPath id="frame"><rect width="1200" height="630"/></clipPath></defs><g clip-path="url(#frame)">';
view+=faces.map(f=>f.svg).join('')+'</g><rect y="630" width="1200" height="40" fill="#163642"/>'+label(600,655,'Illustrative W2 approach · projected from staged Studio geometry',16)+'</svg>';
fs.writeFileSync(path.join(__dirname,'studio-lantern-approach-projection.svg'),view);
