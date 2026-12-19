const fs=require('node:fs'),path=require('node:path');
const read=n=>JSON.parse(fs.readFileSync(path.join(__dirname,n),'utf8'));
const manifest=read('studio_sunny_blockout_manifest.json');
const parts=read('studio_sunny_blockout_readback.json');
const byName=new Map(parts.map(p=>[p.name,p]));
const errors=[];let maxBoxVertexError=0;
if(byName.size!==parts.length)errors.push('Duplicate part names');
for(const b of manifest.boxes){
 const p=byName.get(b.name);if(!p){errors.push('Missing '+b.name);continue}
 const [x,y,z]=b.position,[w,h,d]=b.size,ang=b.yaw||0,c=Math.cos(ang),s=Math.sin(ang);
 for(const dx of [-w/2,w/2])for(const dy of [-h/2,h/2])for(const dz of [-d/2,d/2]){
  const expected=[x+c*dx+s*dz,y+dy,z-s*dx+c*dz];
  const err=Math.min(...p.points.map(v=>Math.hypot(...v.map((n,i)=>n-expected[i]))));
  maxBoxVertexError=Math.max(maxBoxVertexError,err);
  if(err>.05)errors.push('Vertex mismatch '+b.name);
 }
}
for(const t of manifest.triangles)for(const side of ['A','B']){
 if(!byName.has(t.name+'_'+side))errors.push('Missing wedge '+t.name+'_'+side);
}
const plots=parts.filter(p=>/^Plot_\d+_Pad$/.test(p.name));
for(const p of plots){
 const prefix=p.name.replace(/_Pad$/,'');
 for(const kind of ['Showcase','Future'])for(let n=1;n<=3;n++)
  if(!byName.has(prefix+'_'+kind+'_'+n))errors.push('Missing '+prefix+' '+kind+' '+n);
}
if(plots.length!==12)errors.push('Expected 12 plots');
const report={parts:parts.length,terrainTriangles:manifest.triangles.length,boxes:manifest.boxes.length,
 plotPads:plots.length,startingShowcases:parts.filter(p=>/^Plot_\d+_Showcase_\d+$/.test(p.name)).length,
 futureShowcaseReserves:parts.filter(p=>/^Plot_\d+_Future_\d+$/.test(p.name)).length,
 maxBoxVertexError,errors};
fs.writeFileSync(path.join(__dirname,'studio_sunny_blockout_audit.json'),JSON.stringify(report,null,2)+'\n');
console.log(report);if(errors.length)process.exitCode=1;
