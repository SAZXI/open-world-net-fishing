// Illustrative geological study. The mesh is projected into SVG for review.
const fs=require('node:fs');
const path=require('node:path');
let seed=4187;
function rand() { seed=(1664525*seed+1013904223)>>>0; return seed/4294967296; }
const rect=(x,y,w,h,c)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${c}"/>`;
const txt=(x,y,t,n=14,c='#e9f4ec')=>`<text x="${x}" y="${y}" font-size="${n}" fill="${c}">${t}</text>`;
const project=([x,y,z])=>[490+1.43*(x-z),398+.34*(x+z)-.97*y];
const sub=(a,b)=>a.map((v,i)=>v-b[i]);
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const dot=(a,b)=>a.reduce((n,v,i)=>n+v*b[i],0);
const unit=a=>{const l=Math.hypot(...a)||1;return a.map(v=>v/l);};
const light=unit([-.65,.9,.35]);
const faces=[];
function rockColor(y,n,variation) {
  // Weathered bands follow elevation, with restrained differences across faces.
  let base=y<0?[83,109,117]:y<22?[123,130,120]:[112,128,130];
  const band=Math.sin(y*.105+Math.sin(y*.037)*1.8);
  if(y>15 && band>.72) base=[127,137,132];
  const l=.65+.42*Math.max(0,dot(n,light)) + variation;
  return 'rgb('+base.map(v=>Math.max(0,Math.min(255,Math.round(v*l)))).join(',')+')';
}
function tri(a,b,c,axis,cap=false) {
  let n=unit(cross(sub(b,a),sub(c,a)));
  const mid=a.map((v,i)=>(v+b[i]+c[i])/3);
  const outward=cap?[0,1,0]:[mid[0]-axis[0],0,mid[2]-axis[1]];
  if(dot(n,outward)<0) n=n.map(v=>-v);
  faces.push({p:[a,b,c].map(project),depth:mid[0]+mid[2]+.70*mid[1],color:rockColor(mid[1],n,(rand()-.5)*.07)});
}
function mass(cx,cz,levels,segments,stretch,phase=0,lean=[0,0]) {
  const rib=Array.from({length:segments},(_,i)=>.82+rand()*.30+(i%3===0?.11:0));
  const angle=Array.from({length:segments},(_,i)=>phase+2*Math.PI*(i+(rand()-.5)*.32)/segments);
  const rings=levels.map(([y,r],j)=>{
    const t=j/(levels.length-1);
    return angle.map((a,i)=>{
      const radius=r*rib[i]*(.94+rand()*.12);
      const twist=a+Math.sin(t*2.8)*.06;
      return [cx+lean[0]*t+Math.cos(twist)*radius*stretch[0],
        y+(rand()-.5)*Math.min(r*.48,11),
        cz+lean[1]*t+Math.sin(twist)*radius*stretch[1]];
    });
  });
  for(let j=0;j<rings.length-1;j++) {
    const t=(j+.5)/(rings.length-1),axis=[cx+lean[0]*t,cz+lean[1]*t];
    for(let i=0;i<segments;i++) {
      const k=(i+1)%segments,a=rings[j][i],b=rings[j][k],c=rings[j+1][k],d=rings[j+1][i];
      if(rand()<.5) {tri(a,b,c,axis);tri(a,c,d,axis);}
      else {tri(a,b,d,axis);tri(b,c,d,axis);}
    }
  }
  const top=rings.at(-1),center=[cx+lean[0],levels.at(-1)[0]+1,cz+lean[1]];
  for(let i=0;i<segments;i++) tri(top[i],top[(i+1)%segments],center,[cx,cz],true);
}
// A broad, submerged talus apron supports the steep, weathered column.
mass(0,0,[[-100,150],[-78,143],[-49,118],[-22,98],[-3,73],[14,56]],27,[1.12,.93],.12,[-5,0]);
mass(-5,0,[[-22,72],[8,59],[38,50],[70,43],[102,39],[135,36],[167,33],[197,29],[223,24],[245,17],[256,9]],23,[.92,1.1],.32,[-24,8]);
// Uneven buttresses and summit splinters emerge from the main mass.
for(const [x,z,y,r,h,dx,dz] of [
  [-44,-16,-36,34,104,-11,2],[37,20,-35,37,92,10,5],
  [-22,40,-25,29,86,-4,8],[24,-34,-24,26,78,4,-9],
  [-31,-7,168,19,112,-9,2],[0,2,183,17,100,7,-3],
  [-23,20,195,17,116,-7,5],[-8,-16,207,13,89,3,-4],
  [-35,12,221,11,94,-5,1]
]) mass(x,z,[[y,r],[y+h*.27,r*.83],[y+h*.55,r*.64],[y+h*.81,r*.40],[y+h,r*.09]],9,[.88,1.05],rand(),[dx,dz]);
// A low landing shelf and detached fallen blocks soften the waterline.
mass(65,-25,[[-37,50],[-18,42],[-3,34],[5,28]],15,[1.1,.8],.2,[0,0]);
for(let i=0;i<27;i++) {
  const a=rand()*Math.PI*2,r=82+rand()*58,x=Math.cos(a)*r,z=Math.sin(a)*r*.88;
  const size=3+rand()*10,y=-75+(140-r)*.7;
  mass(x,z,[[y-10,size*1.2],[y,size],[y+size*.65,size*.35]],5,[1,.85],rand(),[0,0]);
}
faces.sort((a,b)=>a.depth-b.depth);
let s='<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="650" viewBox="0 0 1000 650"><defs><linearGradient id="sky" x2="0" y2="1"><stop stop-color="#31566b"/><stop offset="1" stop-color="#83aab0"/></linearGradient><linearGradient id="sea" x2="0" y2="1"><stop stop-color="#2c788a"/><stop offset="1" stop-color="#174758"/></linearGradient></defs><g font-family="Arial,sans-serif">';
s+=rect(0,0,1000,650,'#102735')+txt(24,35,'Sunken Reach | weathered pillar study',24)+txt(24,58,'Three-quarter view · illustrative scale',14,'#a9c9cf');
s+='<svg x="24" y="78" width="952" height="530" viewBox="24 78 952 530" overflow="hidden">';
s+=rect(24,78,952,530,'url(#sky)')+rect(24,315,952,293,'url(#sea)');
for(let i=0;i<44;i++) {
  const y=320+rand()*276,x=27+rand()*895,w=7+rand()*42;
  s+=`<path d="M${x} ${y} q${w/2} -2 ${w} 0" stroke="#88b9bf" opacity=".22" fill="none"/>`;
}
for(const f of faces) {
  const points=f.p.map(p=>p.map(v=>v.toFixed(1)).join(',')).join(' ');
  s+=`<polygon points="${points}" fill="${f.color}" stroke="${f.color}" stroke-width=".65"/>`;
}
s+='</svg>';
s+=txt(30,631,'A fractured crown, a steep central column and a broad apron of fallen rock.',14,'#a9c9cf')+'</g></svg>';
fs.writeFileSync(path.join(__dirname,'sunken-reach-pillar-study.svg'),s);
