// Step 8.2 guide data. All coordinates are X/Z in studs, with water at Y=0.
const fs=require('node:fs');
const path=require('node:path');
const {islands,zones,points,route,alternate,shops,seams,bounds}=require('./build_redesign_blueprint.cjs');
const lines=[],labels=[],tiles=[];
const add=(group,name,a,b,width,y,color)=>{
  // Keep each Studio Part below the 2,048-stud size limit.
  const count=Math.ceil(Math.hypot(b[0]-a[0],b[1]-a[1])/1500)||1;
  const at=t=>[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t];
  for(let i=0;i<count;i++)
    lines.push({group,name:count===1?name:name+'_P'+(i+1),a:at(i/count),b:at((i+1)/count),width,y,color});
};
const chain=(group,name,p,width,y,color)=>{
  for(let i=1;i<p.length;i++) add(group,name+'_'+i,p[i-1],p[i],width,y,color);
};
chain('Bounds','WorldBoundary',[[bounds.minX,bounds.maxZ],[bounds.maxX,bounds.maxZ],[bounds.maxX,bounds.minZ],[bounds.minX,bounds.minZ],[bounds.minX,bounds.maxZ]],9,1,'#e9f4ec');
seams.forEach((p,i)=>chain('Zones','Seam'+(i+1),p,5,1.3,'#80b9c4'));
add('Zones','EastDivider',[1000,bounds.maxZ],[1000,-2200],5,1.3,'#80b9c4');
for(let x=0;x<4;x++) for(let z=0;z<4;z++)
  tiles.push({name:'Water_'+x+'_'+z,center:[bounds.minX+500+x*1000,bounds.minZ+600+z*1200],size:[1000,1200]});
for(const o of islands) {
  const ring=Array.from({length:49},(_,i)=>{
    const a=i*Math.PI/24;return [o.x+o.rx*Math.cos(a),o.z+o.rz*Math.sin(a)];
  });
  chain('Footprints',o.id,ring,7,2.2,'#dfbd79');
  labels.push({group:'Footprints',name:o.id,text:o.id+'  '+o.name,p:[o.x,o.z],color:'#ffe0a1',size:[180,48]});
}
function dashes(group,name,a,b,color) {
  const dx=b[0]-a[0],dz=b[1]-a[1],len=Math.hypot(dx,dz);
  for(let d=0,i=0;d<len;d+=75,i++) {
    const end=Math.min(d+42,len);
    add(group,name+'_'+i,[a[0]+dx*d/len,a[1]+dz*d/len],
      [a[0]+dx*end/len,a[1]+dz*end/len],7,3.5,color);
  }
}
for(const [a,b] of route) dashes('MainRoute',a+'_'+b,points[a],points[b],'#ffda8b');
for(const [a,b] of alternate) dashes('EastBranch',a+'_'+b,points[a],points[b],'#8be1dc');
for(const [name,p] of Object.entries(points))
  labels.push({group:'Waypoints',name,text:name,p,color:'#fff2c5',size:[85,38]});
for(const s of shops)
  labels.push({group:'Shops',name:s.id,text:s.id,p:s.p,color:'#f2bd64',size:[60,32]});
const zoneLabels={Sunny:[-680,-280],Harbor:[-920,-950],Driftshore:[-650,-1600],Bluewide:[1750,-1450],Deep:[-930,-2700],Sunken:[-100,-3750]};
for(const z of zones)
  labels.push({group:'Zones',name:z.name,text:z.name,p:zoneLabels[z.name],color:'#bce5eb',size:[200,48]});
function inside(p,poly) {
  let hit=false;
  for(let i=0,j=poly.length-1;i<poly.length;j=i++) {
    const a=poly[i],b=poly[j];
    if((a[1]>p[1])!==(b[1]>p[1]) && p[0]<(b[0]-a[0])*(p[1]-a[1])/(b[1]-a[1])+a[0]) hit=!hit;
  }
  return hit;
}
for(const z of zones) if(!inside(zoneLabels[z.name],z.poly)) throw Error('Zone label outside '+z.name);
const manifest={stage:'8.2',bounds,tiles,lines,labels};
fs.writeFileSync(path.join(__dirname,'studio_world_frame_manifest.json'),JSON.stringify(manifest));
