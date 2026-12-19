// Planning diagrams for Step 5. Coordinates are relative to each island center.
const fs=require('node:fs');
const path=require('node:path');
const regions=[
  {name:'Driftshore',center:[450,-1620],r:[190,160],shop:[50,40],
   coast:[[-160,-35],[-110,-110],[-15,-145],[80,-115],[155,-60],[170,20],[120,90],[20,140],[-70,105],[-125,60]],
   note:['Asymmetric shore','Sand pockets','Rock shelf']},
  {name:'Deep Rift',center:[-540,-2700],r:[80,70],shop:[-54,0],pad:24,
   coast:[[-200,-40],[-170,-125],[-65,-175],[45,-170],[150,-120],[195,-40],[150,-55],[105,-45],[90,-65],[30,-105],[-55,-95],[-85,-35],[-95,35],[-40,95],[45,90],[105,20],[150,-10],[180,55],[105,140],[-5,175],[-115,145],[-195,70]].map(([x,z])=>[x*80/220,z*70/200]),
   note:['Small ring island','East opening','Deep channel']},
  {name:'Sunken Reach',center:[800,-3750],r:[220,210],shop:[50,70],
   coast:[[-190,-30],[-145,-125],[-65,-185],[-15,-120],[35,-170],[125,-115],[190,-20],[140,55],[95,125],[5,160],[-85,125],[-160,65]],
   note:['Single spike pillar','Deep basin','Base landing']}
];
function inside([x,z],poly) {
  let hit=false;
  for(let i=0,j=poly.length-1;i<poly.length;j=i++) {
    const a=poly[i],b=poly[j];
    if((a[1]>z)!==(b[1]>z) && x<(b[0]-a[0])*(z-a[1])/(b[1]-a[1])+a[0]) hit=!hit;
  }
  return hit;
}
for(const r of regions) {
  for(const [x,z] of r.coast) if((x/r.r[0])**2+(z/r.r[1])**2>=1) throw Error(r.name+' coast outside reservation '+[x,z]);
  const half=(r.pad||36)/2;
  for(const dx of [-half,half]) for(const dz of [-half,half])
    if(!inside([r.shop[0]+dx,r.shop[1]+dz],r.coast)) throw Error(r.name+' shop corner outside land '+[dx,dz]);
}
module.exports={regions,inside};
if(require.main===module) {
const rect=(x,y,w,h,c,stroke='none',extra='')=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${c}" stroke="${stroke}" ${extra}/>`;
const txt=(x,y,t,n=14,c='#e9f4ec',extra='')=>`<text x="${x}" y="${y}" font-size="${n}" fill="${c}" ${extra}>${t}</text>`;
let s='<svg xmlns="http://www.w3.org/2000/svg" width="1110" height="830" viewBox="0 0 1110 830"><g font-family="Arial,sans-serif">';
s+=rect(0,0,1110,830,'#102735')+txt(24,35,'Horizon | outer regions',25)+txt(24,60,'Step 5 · proposed shapes and regional roles · north is up',14,'#a9c9cf');
function card(x,y,title,region) {
  let c=rect(0,0,530,350,'#193744','#41606b','rx="10"')+txt(15,28,title,19);
  c+=rect(15,42,325,288,'#236b80','#8bb5bd');
  const xy=([a,b])=>[177.5+a*.65,186+b*.65];
  if(region) {
    const [u,v]=xy([0,0]);
    c+=`<ellipse cx="${u}" cy="${v}" rx="${region.r[0]*.65}" ry="${region.r[1]*.65}" fill="none" stroke="#b9d4d1" stroke-dasharray="4 4"/>`;
    c+=`<polygon points="${region.coast.map(p=>xy(p).join(',')).join(' ')}" fill="#bda371" stroke="#ebd39b"/>`;
    const mid=region.shop;
    for(let i=0;i<region.coast.length && region.name!=='Sunken Reach';i++) {
      const a=region.coast[i],b=region.coast[(i+1)%region.coast.length];
      const p=[(a[0]+b[0])/3,(a[1]+b[1])/3];
      if(inside(p,region.coast)&&inside(a,region.coast)===false) {
        c+=`<polygon points="${[a,b,p].map(q=>xy(q).join(',')).join(' ')}" fill="${['#70905f','#859d6e','#64865e'][i%3]}" opacity=".8"/>`;
      }
    }
    if(region.name==='Sunken Reach') {
      const patches=[
        [[-145,-28],[-110,-105],[-50,-137],[20,-126],[95,-91],[142,-25],[92,41],[12,77],[-83,53]],
        [[-103,-35],[-71,-101],[-12,-119],[52,-93],[105,-45],[65,14],[5,40],[-67,22]],
        [[-67,-47],[-42,-91],[8,-99],[54,-68],[66,-26],[18,12],[-36,0]]
      ];
      patches.forEach((patch,i)=>c+=`<polygon points="${patch.map(q=>xy(q).join(',')).join(' ')}" fill="${['#87938c','#647d83','#4e6873'][i]}" stroke="#9ba9a3" stroke-width=".8"/>`);
      for(const patch of [
        [[-110,-105],[-50,-137],[-42,-91],[-71,-101]],
        [[-71,-101],[-42,-91],[-36,0],[-67,-47]],
        [[8,-99],[54,-68],[18,12],[2,-38]],
        [[54,-68],[105,-45],[65,14],[66,-26]],
        [[-83,53],[-67,22],[-36,0],[12,77]]
      ]) c+=`<polygon points="${patch.map(q=>xy(q).join(',')).join(' ')}" fill="#70858a" opacity=".75"/>`;
    }
    const [sx,sy]=xy(mid);
    c+=rect(sx-5,sy-5,10,10,'#f2bd64','#402d1a');
    c+=txt(352,70,'Reservation',14,'#a9c9cf')+txt(352,91,`${region.r[0]*2} × ${region.r[1]*2} studs`,15);
    region.note.forEach((t,i)=>c+=txt(352,134+i*24,t,14));
    c+=txt(352,232,'Gold square',13,'#f2bd64')+txt(352,250,'Island shop',13,'#a9c9cf');
    c+=txt(352,285,'Center X, Z',13,'#a9c9cf')+txt(352,305,region.center.join(', '),14);
  } else {
    for(let i=0;i<6;i++) c+=`<path d="M${28+i*12} 320 Q${85+i*20} ${220-i*12} ${120+i*25} 53" stroke="#4c879a" stroke-width="1.5" fill="none"/>`;
    c+='<path d="M45 270 Q155 160 305 100" stroke="#9de5e3" stroke-width="3" stroke-dasharray="7 5" fill="none"/>';
    c+=`<circle cx="170" cy="183" r="5" fill="#fff2c5"/>`+txt(179,178,'W7',13,'#fff2c5');
    c+=txt(352,70,'Open water',15)+txt(352,104,'No island shop',14,'#a9c9cf')+txt(352,143,'Sailing branch',14)+txt(352,167,'Fishing water',14)+txt(352,191,'Sparse cues',14);
  }
  return `<g transform="translate(${x} ${y})">${c}</g>`;
}
s+=card(20,82,'Driftshore',regions[0])+card(560,82,'Bluewide',null);
s+=card(20,444,'Deep Rift',regions[1])+card(560,444,'Sunken Reach',regions[2]);
s+=txt(24,817,'Planning silhouettes · dashed ellipses show reserved island space',13,'#a9c9cf')+'</g></svg>';
fs.writeFileSync(path.join(__dirname,'outer-regions-spatial-proposal.svg'),s);

require('./build_sunken_pillar_study.cjs');
}
