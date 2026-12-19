const fs=require('node:fs'),path=require('node:path');
const read=n=>JSON.parse(fs.readFileSync(path.join(__dirname,n),'utf8'));
const m=read('studio_lantern_blockout_manifest.json'),parts=read('studio_lantern_blockout_readback.json');
const byName=new Map(parts.map(p=>[p.name,p])),errors=[];let maxBoxVertexError=0,maxTrailGrade=0;
if(byName.size!==parts.length)errors.push('Duplicate part names');
for(const t of m.triangles)for(const s of ['A','B'])if(!byName.has(t.name+'_'+s))errors.push('Missing '+t.name+'_'+s);
for(const b of m.boxes){
 const p=byName.get(b.name);if(!p){errors.push('Missing '+b.name);continue}
 const [x,y,z]=b.position,[w,h,d]=b.size,c=Math.cos(b.yaw),s=Math.sin(b.yaw);
 for(const u of [-w/2,w/2])for(const v of [-h/2,h/2])for(const q of [-d/2,d/2]){
  const e=[x+c*u+s*q,y+v,z-s*u+c*q],err=Math.min(...p.points.map(a=>Math.hypot(...a.map((n,i)=>n-e[i]))));
  maxBoxVertexError=Math.max(maxBoxVertexError,err);if(err>.05)errors.push('Box mismatch '+b.name);
 }
}
for(const t of m.triangles.filter(t=>t.kind==='trail')){
 const [a,b,c]=t.points,u=b.map((v,i)=>v-a[i]),v=c.map((n,i)=>n-a[i]);
 const n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]];
 maxTrailGrade=Math.max(maxTrailGrade,Math.hypot(n[0],n[2])/Math.abs(n[1]));
}
function corners(b){const [x,,z]=b.position,[w,,d]=b.size,c=Math.cos(b.yaw),s=Math.sin(b.yaw);
 return [-1,1].flatMap(i=>[-1,1].map(j=>[x+c*i*w/2+s*j*d/2,z-s*i*w/2+c*j*d/2]))}
function overlaps(a,b){const A=corners(a),B=corners(b);
 for(const v of [a,b])for(const ax of [[Math.cos(v.yaw),-Math.sin(v.yaw)],[Math.sin(v.yaw),Math.cos(v.yaw)]]){
  const p=A.map(q=>q[0]*ax[0]+q[1]*ax[1]),r=B.map(q=>q[0]*ax[0]+q[1]*ax[1]);
  if(Math.max(...p)<Math.min(...r)||Math.max(...r)<Math.min(...p))return false;
 }return true;
}
const box=n=>m.boxes.find(b=>b.name===n);
for(const [a,b] of [['QuayLanding','Quay_1'],['Quay_1','Quay_2'],['Quay_2','Quay_3'],['Quay_3','BoatDock'],['BoatDock','DockHead']])
 if(!overlaps(box(a),box(b)))errors.push('Disconnected '+a+' / '+b);
const report={parts:parts.length,triangles:m.triangles.length,boxes:m.boxes.length,maxBoxVertexError,maxTrailGrade,
 dockConnectionsChecked:5,exampleGalleonBerth:{center:[-350,-900],hull:[26.5,10.6],dockHeadGap:6.75},errors};
fs.writeFileSync(path.join(__dirname,'studio_lantern_blockout_audit.json'),JSON.stringify(report,null,2)+'\n');
console.log(report);if(errors.length)process.exitCode=1;
