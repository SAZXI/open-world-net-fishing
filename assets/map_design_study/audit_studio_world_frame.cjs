// Audit and draw the Studio readback. Regenerate after exporting a fresh readback.
const fs=require('node:fs');
const path=require('node:path');
const read=f=>JSON.parse(fs.readFileSync(path.join(__dirname,f),'utf8'));
const write=(f,v)=>fs.writeFileSync(path.join(__dirname,f),v);
const m=read('studio_world_frame_manifest.json');
const actual=read('studio_world_frame_readback.json');
const issues=[];
let maxError=0;
for(const line of m.lines) {
  const p=actual[line.group]?.find(row=>row[0]===line.name);
  if(!p) {issues.push('Missing '+line.group+'/'+line.name);continue;}
  const a=[p[1]-p[7]*p[6]/2,p[3]-p[9]*p[6]/2];
  const b=[p[1]+p[7]*p[6]/2,p[3]+p[9]*p[6]/2];
  const error=Math.max(Math.hypot(a[0]-line.a[0],a[1]-line.a[1]),Math.hypot(b[0]-line.b[0],b[1]-line.b[1]));
  maxError=Math.max(maxError,error);
  if(error>1.5) issues.push('Endpoint error '+line.name+': '+error);
}
for(const [group,rows] of Object.entries(actual)) for(const p of rows) {
  if(!p[13]||p[14]||p[15]||p[16]) issues.push('Physics flags '+group+'/'+p[0]);
}
for(const t of m.tiles) {
  const p=actual.Water.find(row=>row[0]===t.name);
  if(!p || Math.abs(p[1]-t.center[0])>.01 || Math.abs(p[3]-t.center[1])>.01 ||
    Math.abs(p[4]-t.size[0])>.01 || Math.abs(p[6]-t.size[1])>.01 || Math.abs(p[2]+.5)>.01)
    issues.push('Water tile mismatch '+t.name);
}
for(const label of m.labels) {
  const p=actual[label.group]?.find(row=>row[0]===label.name);
  if(!p || p[17]!==label.text || Math.hypot(p[1]-label.p[0],p[3]-label.p[1])>.01)
    issues.push('Label mismatch '+label.name);
}
const report={stage:'8.2',waterTiles:actual.Water.length,guideSegments:m.lines.length,labels:m.labels.length,
  maxEndpointErrorStuds:Math.round(maxError*1000)/1000,issues,
  preview:'Temporary Workspace preview removed. Studio screen captures returned blank.',
  verification:'Studio geometry readback compared with the blueprint manifest.'};
write('studio_world_frame_audit.json',JSON.stringify(report,null,2)+'\n');
if(issues.length) throw Error(JSON.stringify(report));
const esc=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('"','&quot;');
const xy=(x,z)=>[48+(x-m.bounds.minX)*.13,100+(z-m.bounds.minZ)*.13];
const rect=(x,y,w,h,c,stroke='none')=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${c}" stroke="${stroke}"/>`;
const txt=(x,y,t,n=14,c='#e9f4ec',extra='')=>`<text x="${x}" y="${y}" font-size="${n}" fill="${c}" ${extra}>${esc(t)}</text>`;
const rgb=p=>'rgb('+p.slice(10,13).join(',')+')';
let s='<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="820" viewBox="0 0 1080 820"><g font-family="Arial,sans-serif">';
s+=rect(0,0,1080,820,'#102735')+txt(24,35,'Horizon | world frame readback',25)+txt(24,60,'Step 8.2 · top-down view of staged Studio guides · north is up',14,'#a9c9cf');
for(const p of actual.Water) {
  const [x,y]=xy(p[1]-p[4]/2,p[3]-p[6]/2);
  s+=rect(x,y,p[4]*.13,p[6]*.13,rgb(p));
}
for(let x=-1000;x<=2500;x+=500) {
  const [u,v]=xy(x,m.bounds.maxZ);
  s+=`<path d="M${u} 100 V724" stroke="#83adba" stroke-width=".5" opacity=".55"/>`+txt(u,741,x,11,'#a9c9cf','text-anchor="middle"');
}
for(let z=-4500;z<=0;z+=500) {
  const [u,v]=xy(m.bounds.minX,z);
  s+=`<path d="M48 ${v} H568" stroke="#83adba" stroke-width=".5" opacity=".55"/>`+txt(43,v+4,z,10,'#a9c9cf','text-anchor="end"');
}
for(const group of ['Zones','Bounds','Footprints','MainRoute','EastBranch']) {
  for(const p of actual[group]) {
    if(p[6]<3) continue;
    const a=xy(p[1]-p[7]*p[6]/2,p[3]-p[9]*p[6]/2),b=xy(p[1]+p[7]*p[6]/2,p[3]+p[9]*p[6]/2);
    s+=`<path d="M${a.join(' ')} L${b.join(' ')}" stroke="${rgb(p)}" stroke-width="${Math.max(.85,p[4]*.145)}" fill="none"/>`;
  }
}
for(const group of ['Zones','Footprints','Waypoints','Shops']) {
  for(const p of actual[group]) {
    if(!p[17]) continue;
    const [x,y]=xy(p[1],p[3]);
    if(group==='Waypoints'||group==='Shops') s+=`<circle cx="${x}" cy="${y}" r="3.5" fill="${rgb(p)}" stroke="#102735"/>`;
    const anchor=group==='Waypoints'||group==='Shops'?'start':'middle';
    const u=anchor==='start'?x+6:x,v=anchor==='start'?y-5:y+4;
    s+=txt(u,v,p[17],group==='Zones'?11:12,rgb(p),`text-anchor="${anchor}" font-weight="bold" stroke="#16384b" stroke-width="2.5" paint-order="stroke"`);
  }
}
s+=txt(610,115,'Guide key',19);
for(const [i,[c,t]] of [['#e9f4ec','World bounds'],['#80b9c4','Zone boundaries'],['#dfbd79','Island reservations'],['#ffda8b','Main sailing route'],['#8be1dc','Eastern branch'],['#f2bd64','Island shops']].entries())
  s+=rect(610,134+i*34,19,12,c)+txt(640,145+i*34,t,15);
s+=txt(610,375,'World frame',19)+txt(610,402,`X ${m.bounds.minX} to ${m.bounds.maxX}`,15)+txt(610,426,`Z ${m.bounds.minZ} to ${m.bounds.maxZ}`,15)+txt(610,450,'Water surface Y = 0',15);
s+=txt(610,497,'Readback checks',19)+txt(610,525,`${actual.Water.length} water tiles`,15)+txt(610,550,`${m.lines.length} guide segments`,15)+txt(610,575,`${m.labels.length} labels`,15)+txt(610,600,'All guides anchored and noncollidable',14,'#a9c9cf');
s+=txt(610,651,'Guide widths enlarged slightly for legibility.',13,'#a9c9cf')+txt(610,674,'Island outlines reserve space for later blockout.',13,'#a9c9cf');
s+=txt(24,799,'Derived from staged Studio parts · temporary viewport preview removed',13,'#a9c9cf')+'</g></svg>';
write('studio-world-frame-readback.svg',s);
console.log(JSON.stringify(report,null,2));
