// Planning visualization. The height field is illustrative and is not game terrain.
const fs=require('node:fs');
const path=require('node:path');
const {islands,zones,points,route,alternate,bounds}=require('./build_redesign_blueprint.cjs');
const depths={Sunny:-12,Harbor:-20,Driftshore:-30,Bluewide:-45,Deep:-65,Sunken:-90};
let seed=2731;
const rand=()=>{seed=(1664525*seed+1013904223)>>>0;return seed/4294967296;};
const smooth=t=>{t=Math.max(0,Math.min(1,t));return t*t*(3-2*t);};
function segDist(p,a,b) {
  const dx=b[0]-a[0],dz=b[1]-a[1],den=dx*dx+dz*dz;
  const t=den?Math.max(0,Math.min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dz)/den)):0;
  return Math.hypot(p[0]-a[0]-t*dx,p[1]-a[1]-t*dz);
}
function polyDist(p,poly) {
  let inside=false,d=Infinity;
  for(let i=0,j=poly.length-1;i<poly.length;j=i++) {
    const a=poly[i],b=poly[j];
    if((a[1]>p[1])!==(b[1]>p[1]) && p[0]<(b[0]-a[0])*(p[1]-a[1])/(b[1]-a[1])+a[0]) inside=!inside;
    d=Math.min(d,segDist(p,a,b));
  }
  return inside?0:d;
}
function height(x,z) {
  let sum=0,weight=0;
  for(const zone of zones) {
    const d=polyDist([x,z],zone.poly),w=Math.exp(-.5*(d/180)**2);
    sum+=w*depths[zone.name];weight+=w;
  }
  let y=sum/weight;
  y+=2.8*Math.sin(x*.009+Math.sin(z*.005))*Math.cos(z*.008)+1.4*Math.sin(x*.025+z*.017);
  for(const o of islands) {
    const r=Math.hypot((x-o.x)/o.rx,(z-o.z)/o.rz);
    const d=Math.max(0,r-1)*Math.min(o.rx,o.rz);
    let w=1-smooth(d/220);
    const shelf=-5-d*.12;
    if(o.id==='D') w*=smooth((r-.40)/.45);
    y=y+(Math.max(y,shelf)-y)*w;
    if(o.id==='D' && r<.72) y-=30*(1-smooth(r/.72));
  }
  const driftChannel=segDist([x,z],[200,-1490],[80,-1900]);
  y-=13*Math.exp(-.5*(driftChannel/70)**2);
  const riftChannel=segDist([x,z],[-540,-2700],[-160,-2700]);
  y-=18*Math.exp(-.5*(riftChannel/60)**2);
  return Math.min(-2,y);
}
module.exports={height,segDist,polyDist,smooth};
if(require.main===module) {
const xy=([x,z])=>[48+(x-bounds.minX)*.13,100+(z-bounds.minZ)*.13];
const rect=(x,y,w,h,c,stroke='none')=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${c}" stroke="${stroke}"/>`;
const txt=(x,y,t,n=14,c='#e9f4ec',extra='')=>`<text x="${x}" y="${y}" font-size="${n}" fill="${c}" ${extra}>${t}</text>`;
const polygon=(p,c,stroke=c)=>`<polygon points="${p.map(q=>q.join(',')).join(' ')}" fill="${c}" stroke="${stroke}" stroke-width=".6"/>`;
const stops=[[-115,[25,51,83]],[-90,[36,65,105]],[-65,[47,86,127]],[-45,[49,112,146]],[-30,[52,142,158]],[-20,[83,163,164]],[-10,[142,187,163]],[-2,[213,199,151]]];
function color(y,v) {
  let a=stops[0],b=stops.at(-1);
  for(let i=1;i<stops.length;i++) if(y<=stops[i][0]) {a=stops[i-1];b=stops[i];break;}
  const t=Math.max(0,Math.min(1,(y-a[0])/(b[0]-a[0])));
  return 'rgb('+a[1].map((c,i)=>Math.round(Math.max(0,Math.min(255,c+(b[1][i]-c)*t+v)))).join(',')+')';
}
let s='<svg xmlns="http://www.w3.org/2000/svg" width="1100" height="820" viewBox="0 0 1100 820"><g font-family="Arial,sans-serif">';
s+=rect(0,0,1100,820,'#102735')+txt(24,35,'Horizon | seabed proposal',25)+txt(24,60,'Illustrative depth field · north is up · water surface Y 0',14,'#a9c9cf');
s+=rect(48,100,520,624,'#225c79','#9db8c2');
const grid=[];
for(let j=0;j<=48;j++) {
  grid[j]=[];
  for(let i=0;i<=40;i++) {
    const x=bounds.minX+i*100+(i===0||i===40?0:(rand()-.5)*48);
    const z=bounds.minZ+j*100+(j===0||j===48?0:(rand()-.5)*48);
    grid[j][i]={p:[x,z],y:height(x,z)};
  }
}
for(let j=0;j<48;j++) for(let i=0;i<40;i++) {
  const a=grid[j][i],b=grid[j][i+1],c=grid[j+1][i+1],d=grid[j+1][i];
  for(const tri of (rand()<.5?[[a,b,c],[a,c,d]]:[[a,b,d],[b,c,d]])) {
    const y=tri.reduce((n,p)=>n+p.y,0)/3;
    s+=polygon(tri.map(v=>xy(v.p)),color(y,(rand()-.5)*6));
  }
}
for(const o of islands) {
  const [x,y]=xy([o.x,o.z]);
  s+=`<ellipse cx="${x}" cy="${y}" rx="${o.rx*.13*.82}" ry="${o.rz*.13*.82}" fill="#a9966d" stroke="#e6cf96" stroke-width="1"/>`;
  if(o.id==='D') s+=`<ellipse cx="${x}" cy="${y}" rx="${o.rx*.13*.42}" ry="${o.rz*.13*.42}" fill="#345f87"/>`;
  s+=txt(x,y+4,o.id,11,'#102735','text-anchor="middle" font-weight="bold"');
}
for(const [a,b] of [...route,...alternate]) {
  const [x,y]=xy(points[a]),[u,v]=xy(points[b]);
  s+=`<path d="M${x} ${y} L${u} ${v}" stroke="#fff0bb" stroke-width="1.4" stroke-dasharray="4 3" fill="none"/>`;
}
s+=txt(48,746,'A–E  Island reservations',13,'#a9c9cf')+txt(290,746,'Dashed lines  Sailing routes',13,'#fff0bb');
s+=txt(48,775,'Depth colors are illustrative. Island outlines are simplified.',13,'#a9c9cf');
s+=txt(610,110,'Depth below water',19);
for(let i=0;i<stops.length;i++) {
  const [y,c]=stops.at(-1-i);
  s+=rect(610+i*64,130,64,18,'rgb('+c.join(',')+')');
  if(i===0||i===2||i===4||i===6) s+=txt(610+i*64,168,String(y),12,'#c1d8d7');
}
s+=txt(610,197,'Proposed sections',19)+txt(610,220,'Vertical scale exaggerated',13,'#a9c9cf');
function section(y,title,shape,facets) {
  let q=rect(610,y,460,160,'#193744','#41606b')+txt(624,y+22,title,16);
  q+=rect(624,y+33,432,112,'#286b82');
  q+=`<g transform="translate(624 ${y+33})"><path d="${shape}" fill="#a58d66"/>${facets}<path d="M0 44 H432" stroke="#b8d9d8" stroke-dasharray="5 4" fill="none"/></g>`;
  return q;
}
s+=section(235,'Sunny cove · sand shelf','M0 75 L40 66 L90 55 L143 47 L194 41 L224 31 L261 27 L300 36 L343 44 L386 55 L432 61 L432 112 L0 112Z','<path d="M0 75 L40 66 L90 55 L143 47 L194 41 L224 31 L261 27 L300 36 L343 44 L386 55 L432 61" stroke="#e1cb92" stroke-width="5" fill="none"/>');
s+=section(405,'Driftshore · offset channel','M0 60 L35 51 L65 42 L100 48 L136 58 L166 66 L198 87 L230 92 L264 82 L305 68 L348 65 L390 74 L432 78 L432 112 L0 112Z','<path d="M0 60 L35 51 L65 42 L100 48 L136 58 L166 66" stroke="#75878b" stroke-width="6" fill="none"/><path d="M198 87 L230 92 L264 82 L305 68" stroke="#c6ad7d" stroke-width="4" fill="none"/>');
s+=section(575,'Sunken Reach · pillar foundation','M0 99 L53 94 L100 96 L150 91 L174 78 L190 57 L200 31 L211 17 L220 29 L232 23 L245 52 L261 77 L287 88 L327 93 L379 91 L432 97 L432 112 L0 112Z','<path d="M150 91 L174 78 L190 57 L200 31 L211 17 L220 29 L232 23 L245 52 L261 77 L287 88" stroke="#75878b" stroke-width="5" fill="none"/>');
s+=txt(610,770,'Sections show forms, not surveyed depths.',13,'#a9c9cf');
s+=txt(24,810,'Step 6 · planning study',12,'#a9c9cf')+'</g></svg>';
fs.writeFileSync(path.join(__dirname,'seabed-spatial-proposal.svg'),s);
}
