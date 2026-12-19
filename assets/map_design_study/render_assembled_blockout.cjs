const fs=require('node:fs'),path=require('node:path'),dir=__dirname;
const read=n=>JSON.parse(fs.readFileSync(path.join(dir,n),'utf8'));
const {bounds,points,route,alternate}=require('./build_redesign_blueprint.cjs');
const xy=([x,,z])=>[55+(x-bounds.minX)*.15,100+(z-bounds.minZ)*.15];
const color=c=>'rgb('+c.join(',')+')';
const text=(x,y,s,n=15)=>`<text x="${x}" y="${y}" font-size="${n}" font-family="Arial" fill="#f4ead0">${s}</text>`;
const polygon=(p,c)=>`<polygon points="${p.map(q=>xy(q).join(',')).join(' ')}" fill="${c}"/>`;
let s='<svg xmlns="http://www.w3.org/2000/svg" width="1120" height="860"><rect width="1120" height="860" fill="#102735"/>';
s+=text(24,36,'Horizon · assembled blockout',24)+text(24,60,'Plan view from staged geometry manifests · north up');
for(const t of read('studio_seabed_manifest.json'))s+=polygon(t.points,color(t.color));
for(const file of ['studio_sunny_blockout_manifest.json','studio_lantern_blockout_manifest.json','studio_outer_blockout_manifest.json']){
 const m=read(file),ts=m.triangles.slice().sort((a,b)=>Math.max(...a.points.map(p=>p[1]))-Math.max(...b.points.map(p=>p[1])));
 for(const t of ts)s+=polygon(t.points,color(t.color));
 for(const b of m.boxes){
  const [x,y,z]=b.position,[w,h,d]=b.size,a=b.yaw||0,c=Math.cos(a),v=Math.sin(a);
  if(y<0)continue;
  const corners=[[-1,-1],[1,-1],[1,1],[-1,1]].map(([i,j])=>[x+c*i*w/2+v*j*d/2,y,z-v*i*w/2+c*j*d/2]);
  s+=polygon(corners,color(b.color));
 }
}
for(const [a,b] of [...route,...alternate]){
 const [x,y]=xy([points[a][0],0,points[a][1]]),[u,v]=xy([points[b][0],0,points[b][1]]);
 s+=`<path d="M${x} ${y} L${u} ${v}" stroke="#fff0bb" stroke-dasharray="4 4" fill="none"/>`;
}
for(const [x,z,n] of [[250,-270,'Sunny Island'],[-560,-930,'Lantern Harbor'],[450,-1620,'Driftshore'],[1650,-1950,'Bluewide'],[-540,-2700,'Deep Rift'],[800,-3750,'Sunken Reach']]){
 const [u,v]=xy([x,0,z]);s+=text(u+12,v-12,n,15);
}
s+=text(710,130,'Review view',20)+text(710,165,'Gold dashes · sailing routes')+text(710,193,'Land and floor from generated manifests')+
 text(710,221,'Water surface omitted for depth review')+text(710,270,'Staged in ServerStorage',17)+text(710,298,'Live world remains unchanged')+'</svg>';
fs.writeFileSync(path.join(dir,'assembled-blockout-plan.svg'),s);
