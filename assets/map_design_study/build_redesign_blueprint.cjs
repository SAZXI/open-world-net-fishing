// Proposed planning coordinates only. This does not change Roblox or src/.
const fs = require('node:fs');
const path = require('node:path');
const dir = __dirname;
const islands = [
  {id:'A',name:'Sunny Island',zone:'Sunny',x:250,z:-270,rx:600,rz:330},
  {id:'B',name:'Lantern Harbor',zone:'Harbor',x:-560,z:-930,rx:260,rz:200},
  {id:'C',name:'Drift Island',zone:'Driftshore',x:450,z:-1620,rx:190,rz:160},
  {id:'D',name:'Rift Ring Island',zone:'Deep',x:-540,z:-2700,rx:80,rz:70},
  {id:'E',name:'Sunken Island',zone:'Sunken',x:800,z:-3750,rx:220,rz:210}
];
const bounds={minX:-1300,maxX:2700,minZ:-4520,maxZ:280,waterY:0};
const s1=[[-1300,-620],[-1100,-620],[-500,-700],[100,-680],[600,-650],[1000,-670]];
const s2=[[-1300,-1190],[-1100,-1190],[-500,-1240],[0,-1280],[500,-1230],[1000,-1250]];
const s3=[[-1300,-2150],[-1100,-2150],[-500,-2210],[200,-2250],[1000,-2200],[1750,-2150],[2500,-2200],[2700,-2200]];
const s4=[[-1300,-3260],[-1100,-3260],[-400,-3320],[400,-3280],[1200,-3350],[1900,-3290],[2500,-3300],[2700,-3300]];
const rev=a=>[...a].reverse();
const zones=[
  {name:'Sunny',color:'#26889b',poly:[[-1300,280],[1000,280],...rev(s1)]},
  {name:'Harbor',color:'#397e94',poly:[...s1,...rev(s2)]},
  {name:'Driftshore',color:'#286d88',poly:[...s2,...rev(s3.filter(p=>p[0]<=1000))]},
  {name:'Bluewide',color:'#265782',poly:[[1000,280],[2700,280],...rev(s3.filter(p=>p[0]>=1000))]},
  {name:'Deep',color:'#344d78',poly:[...s3,...rev(s4)]},
  {name:'Sunken',color:'#363e65',poly:[...s4,[2700,-4520],[-1300,-4520]]}
];
const points={
  W1:[300,-660],W2:[-200,-930],W3:[140,-1620],W4:[-200,-2700],
  W5:[800,-3360],W6:[450,-1150],W7:[1650,-1950]
};
const shops=[
  {id:'P1',island:'A',p:[360,-420]},
  {id:'P2',island:'B',p:[-480,-880]},
  {id:'P3',island:'C',p:[500,-1580]},
  {id:'P4',island:'D',p:[-594,-2700]},
  {id:'P5',island:'E',p:[850,-3680]}
];
const route=[['W1','W2'],['W2','W3'],['W3','W4'],['W4','W5']];
const alternate=[['W3','W6'],['W6','W7'],['W7','W5']];
const point=(id)=>points[id];
function inside(p,poly) {
  let hit=false;
  for(let i=0,j=poly.length-1;i<poly.length;j=i++) {
    const [a,b]=[poly[i],poly[j]];
    if((a[1]>p[1])!==(b[1]>p[1]) && p[0]<(b[0]-a[0])*(p[1]-a[1])/(b[1]-a[1])+a[0]) hit=!hit;
  }
  return hit;
}
const cross=(a,b,c)=>(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);
function pointSegment(p,a,b) {
  const dx=b[0]-a[0],dy=b[1]-a[1],den=dx*dx+dy*dy;
  const t=den?Math.max(0,Math.min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/den)):0;
  return Math.hypot(p[0]-a[0]-t*dx,p[1]-a[1]-t*dy);
}
function segmentDistance(a,b,c,d) {
  if(cross(a,b,c)*cross(a,b,d)<0 && cross(c,d,a)*cross(c,d,b)<0) return 0;
  return Math.min(pointSegment(a,c,d),pointSegment(b,c,d),pointSegment(c,a,b),pointSegment(d,a,b));
}
const ring=o=>Array.from({length:720},(_,i)=>{
  const t=i*Math.PI/360; return [o.x+o.rx*Math.cos(t),o.z+o.rz*Math.sin(t)];
});
const rings=islands.map(ring);
const area=poly=>Math.abs(poly.reduce((n,p,i)=>{const q=poly[(i+1)%poly.length];return n+p[0]*q[1]-q[0]*p[1];},0))/2;
const totalArea=zones.reduce((n,z)=>n+area(z.poly),0);
if(totalArea!==(bounds.maxX-bounds.minX)*(bounds.maxZ-bounds.minZ)) throw Error('Zone area mismatch '+totalArea);
islands.forEach((o,i)=>{
  const poly=zones.find(z=>z.name===o.zone).poly;
  if(!rings[i].every(p=>inside(p,poly))) throw Error('Island outside zone '+o.id);
});
shops.forEach(s=>{
  const o=islands.find(i=>i.id===s.island);
  if(Math.hypot((s.p[0]-o.x)/o.rx,(s.p[1]-o.z)/o.rz)>=1) throw Error('Shop outside footprint '+s.id);
  if(!inside(s.p,zones.find(z=>z.name===o.zone).poly)) throw Error('Shop outside zone '+s.id);
});
const checks=[];
for(const [a,b] of [...route,...alternate]) {
  let min=Infinity,nearest='';
  islands.forEach((o,i)=>{
    const ra=rings[i];
    if(inside(point(a),ra)||inside(point(b),ra)) {min=0;nearest=o.name;return;}
    for(let j=0;j<ra.length;j++) {
      const d=segmentDistance(point(a),point(b),ra[j],ra[(j+1)%ra.length]);
      if(d<min){min=d;nearest=o.name;}
    }
  });
  if(min<60) throw Error('Clearance below 60 on '+a+'-'+b+': '+min);
  checks.push({segment:a+'–'+b,length:Math.round(Math.hypot(point(a)[0]-point(b)[0],point(a)[1]-point(b)[1])),clearance:Math.floor(min),nearest});
}
module.exports={islands,zones,points,route,alternate,shops,bounds,seams:[s1,s2,s3,s4]};
if(require.main===module) {
console.log(JSON.stringify({zoneArea:totalArea,checks},null,2));
const xy=([x,z])=>[72+(x-bounds.minX)*.125,80+(z-bounds.minZ)*.125];
const txt=(x,y,t,size=14,color='#eaf6f4',anchor='start')=>'<text x="'+x+'" y="'+y+'" font-size="'+size+'" fill="'+color+'" text-anchor="'+anchor+'">'+t+'</text>';
const poly=(p,c)=>'<polygon points="'+p.map(xy).map(v=>v.join(',')).join(' ')+'" fill="'+c+'" stroke="#92b7c1" stroke-width="1"/>';
const line=(a,b,c,w=1,d='')=>{
  const [x,y]=xy(a),[u,v]=xy(b);
  return '<path d="M'+x+' '+y+' L'+u+' '+v+'" fill="none" stroke="'+c+'" stroke-width="'+w+'" '+(d?'stroke-dasharray="'+d+'"':'')+'/>';
};
let svg='<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="760" viewBox="0 0 1000 760"><rect width="1000" height="760" rx="12" fill="#102735"/><g font-family="Arial,sans-serif">';
svg+=txt(24,32,'Horizon | proposed spatial blueprint',23)+txt(24,55,'Plan view • equal X/Z scale • 500-stud grid',14);
zones.forEach(z=>svg+=poly(z.poly,z.color));
for(let x=-1000;x<=2500;x+=500) {
  svg+=line([x,bounds.minZ],[x,bounds.maxZ],'#abc9cf',.55);
  svg+=txt(xy([x,bounds.maxZ])[0],705,String(x),11,'#b9d1d5','middle');
}
for(let z=-4500;z<=0;z+=500) {
  svg+=line([bounds.minX,z],[bounds.maxX,z],'#abc9cf',.55);
  svg+=txt(65,xy([bounds.minX,z])[1]+4,String(z),11,'#b9d1d5','end');
}
islands.forEach(o=>{
  const [x,y]=xy([o.x,o.z]);
  svg+='<ellipse cx="'+x+'" cy="'+y+'" rx="'+o.rx*.125+'" ry="'+o.rz*.125+'" fill="#b49e6a" stroke="#f2d595" stroke-width="1.5"/>';
  svg+=txt(x,y+5,o.id,15,'#102735','middle');
});
route.forEach(([a,b])=>svg+=line(point(a),point(b),'#ffe1a1',2.6,'7 5'));
alternate.forEach(([a,b])=>svg+=line(point(a),point(b),'#9de5e3',2.6,'5 5'));
shops.forEach(s=>{
  const [x,y]=xy(s.p);svg+='<rect x="'+(x-3.5)+'" y="'+(y-3.5)+'" width="7" height="7" fill="#f2bd64" stroke="#402d1a"/>';
  svg+=txt(x+5,y-6,s.id,10,'#402d1a');
});
Object.entries(points).forEach(([id,p])=>{
  const [x,y]=xy(p);svg+='<circle cx="'+x+'" cy="'+y+'" r="3.5" fill="#fff2c5" stroke="#102735"/>';
  svg+=txt(x+6,y-5,id,12,'#fff2c5');
});
svg+=txt(620,95,'North ↑  (−Z)',17)+txt(620,130,'Land footprints',17);
islands.forEach((o,i)=>{svg+=txt(620,157+i*23,o.id+'  '+o.name+'  ('+o.x+', '+o.z+')',14);});
svg+=txt(620,295,'Water zones',17);
zones.forEach((z,i)=>{svg+='<rect x="620" y="'+(310+i*23)+'" width="13" height="13" fill="'+z.color+'" stroke="#a9c5cd"/>';svg+=txt(642,322+i*23,z.name,14);});
svg+=txt(620,478,'Routes',17)+txt(620,504,'Gold dashes  •  main route',14,'#ffe1a1')+txt(620,528,'Teal dashes  •  eastern branch',14,'#9de5e3')+txt(620,552,'Gold squares  •  island shops',14,'#f2bd64');
svg+=txt(620,593,'W1–W5  •  main approaches',14)+txt(620,617,'W6–W7  •  branch waypoints',14);
svg+=txt(620,654,'Footprints are planning ellipses.',13)+txt(620,675,'Detailed shorelines remain open.',13);
svg+=txt(72,743,'X east →  •  Z labels at left  •  water surface Y = 0',13);
svg+='</g></svg>';
fs.writeFileSync(path.join(dir,'redesign-blueprint.svg'),svg);
}
