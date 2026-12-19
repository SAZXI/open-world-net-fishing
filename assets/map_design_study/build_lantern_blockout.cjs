const fs=require('node:fs'),path=require('node:path');
const {coast:original,inside}=require('./build_lantern_harbor_proposal.cjs');
// Widen the northern headland slightly beneath the arch supports.
const coast=original.flatMap(p=>p[0]===-400&&p[1]===-1030?[[-405,-1042],[-380,-1032]]:[p]);
const triangles=[],boxes=[],surface=[];
const colors={sand:[193,161,105],grass:[102,149,96],rock:[121,112,89],ridge:[95,123,85],
 wood:[157,110,68],path:[217,194,141],dark:[76,69,58],cream:[227,211,161],
 red:[170,89,60],light:[248,195,91],glass:[76,153,164]};
const xyz=(p,y)=>[p[0],y,p[1]];
function tri(name,a,b,c,col,kind='land'){triangles.push({name,points:[a,b,c],color:colors[col],kind});if(kind==='land')surface.push([a,b,c])}
function quad(n,a,b,c,d,col,kind='land'){tri(n+'a',a,b,c,col,kind);tri(n+'b',a,c,d,col,kind)}
function box(name,x,y,z,w,h,d,col,group,yaw=0){boxes.push({name,position:[x,y,z],size:[w,h,d],color:colors[col],group,yaw})}
const cross=(a,b,c)=>(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);
function area(p){return p.reduce((s,a,i)=>{const b=p[(i+1)%p.length];return s+a[0]*b[1]-a[1]*b[0]},0)}
function triangulate(poly){
 const p=poly.slice();if(area(p)<0)p.reverse();const out=[];
 while(p.length>3){let ok=false;for(let i=0;i<p.length;i++){
  const a=p[(i+p.length-1)%p.length],b=p[i],c=p[(i+1)%p.length];
  if(cross(a,b,c)<=1e-8)continue;
  if(p.some(q=>q!==a&&q!==b&&q!==c&&cross(a,b,q)>=-1e-8&&cross(b,c,q)>=-1e-8&&cross(c,a,q)>=-1e-8))continue;
  out.push([a,b,c]);p.splice(i,1);ok=true;break;
 }if(!ok)throw Error('Triangulation failed')}
 out.push(p);return out;
}
function inset(poly,d){
 const sign=area(poly)>0?1:-1;
 return poly.map((p,i)=>{
  const a=poly[(i+poly.length-1)%poly.length],b=poly[(i+1)%poly.length];
  const norm=(u,v)=>{const x=v[0]-u[0],z=v[1]-u[1],l=Math.hypot(x,z);return [-z/l*sign,x/l*sign]};
  const n=norm(a,p),m=norm(p,b),den=1+n[0]*m[0]+n[1]*m[1];
  return [p[0]+d*(n[0]+m[0])/den,p[1]+d*(n[1]+m[1])/den];
 });
}
const inner=inset(coast,8);
if(inner.some(p=>!inside(p,coast)))throw Error('Invalid inset');
for(let i=0;i<coast.length;i++){
 const j=(i+1)%coast.length,a=coast[i],b=coast[j],c=inner[j],d=inner[i];
 quad('Beach_'+i,xyz(a,1.3),xyz(b,1.3),xyz(c,2.8),xyz(d,2.8),'sand');
 const dx=b[0]-a[0],dz=b[1]-a[1];
 box('ShoreWall_'+i,(a[0]+b[0])/2,-8.4,(a[1]+b[1])/2,.6,19.4,Math.hypot(dx,dz),'sand','Terrain',Math.atan2(dx,dz));
}
for(const [i,t] of triangulate(inner).entries())tri('Grass_'+i,...t.map(p=>xyz(p,2.8)),'grass');
const base=[[-712,-1029],[-675,-1068],[-635,-1081],[-594,-1051],[-581,-1018],[-625,-990],[-681,-987],[-704,-1007]];
if(base.some(p=>!inside(p,coast)))throw Error('Hill outside coast');
// Match the outer ring order to the summit around its center.
const ring=base.slice().sort((a,b)=>Math.atan2(a[1]+1040,a[0]+650)-Math.atan2(b[1]+1040,b[0]+650));
const cap=ring.map(p=>{const a=Math.atan2(p[1]+1040,p[0]+650);return [-650+15*Math.cos(a),-1060+15*Math.sin(a)]});
for(let i=0;i<ring.length;i++){const j=(i+1)%ring.length;
 quad('Hill_'+i,xyz(ring[i],2.82),xyz(ring[j],2.82),xyz(cap[j],17.5),xyz(cap[i],17.5),i%3===0?'rock':'ridge');
}
for(const [i,t] of triangulate(cap).entries())tri('Summit_'+i,...t.map(p=>xyz(p,17.5)),'ridge');
function height(x,z){
 let y=-Infinity;
 for(const [a,b,c] of surface){
  const den=(b[2]-c[2])*(a[0]-c[0])+(c[0]-b[0])*(a[2]-c[2]);
  if(Math.abs(den)<1e-8)continue;
  const u=((b[2]-c[2])*(x-c[0])+(c[0]-b[0])*(z-c[2]))/den;
  const v=((c[2]-a[2])*(x-c[0])+(a[0]-c[0])*(z-c[2]))/den;
  if(u>=-1e-6&&v>=-1e-6&&u+v<=1.000001)y=Math.max(y,u*a[1]+v*b[1]+(1-u-v)*c[1]);
 }
 return y;
}
function trail(name,points,width){
 let n=0;
 for(let k=1;k<points.length;k++){
  const a=points[k-1],b=points[k],dx=b[0]-a[0],dz=b[1]-a[1],len=Math.hypot(dx,dz),steps=Math.ceil(len/5);
  const at=(t,side)=>{const x=a[0]+dx*t-dz/len*width/2*side,z=a[1]+dz*t+dx/len*width/2*side,y=height(x,z);
   if(!Number.isFinite(y))throw Error('Trail outside land '+name+' '+[x,z]);return [x,y+.2,z]};
  for(let i=0;i<steps;i++)quad(name+'_'+n++,at(i/steps,-1),at((i+1)/steps,-1),at((i+1)/steps,1),at(i/steps,1),'path','trail');
 }
}
trail('LighthouseTrail',[[-585,-1000],[-650,-1060]],7);
trail('HarborTrail',[[-585,-1000],[-540,-925],[-520,-899],[-493,-880]],8);
trail('HeadlandTrail',[[-585,-1000],[-560,-1060],[-470,-1040],[-395,-1015],[-380,-1015]],6);
trail('ShopApproach',[[-480,-880],[-490,-905]],6);
trail('QuayApproach',[[-540,-925],[-506,-932]],7);
box('ShopPad',-480,2.65,-880,36,.8,36,'path','Facilities');
box('ShopMass',-480,7,-880,24,8,20,'wood','Facilities');
box('ShopRoof',-480,11.5,-880,28,1.2,24,'red','Facilities');
box('FishBuyerGuide',-491,3.2,-892,7,.15,5,'cream','Facilities');
box('GearStallGuide',-472,3.2,-892,7,.15,5,'cream','Facilities');
function deck(name,a,b,w){
 const dx=b[0]-a[0],dz=b[1]-a[1],len=Math.hypot(dx,dz),yaw=Math.atan2(dx,dz);
 box(name,(a[0]+b[0])/2,2.65,(a[1]+b[1])/2,w,.7,len+2,'wood','Docks',yaw);
 for(let i=0;i<=Math.ceil(len/18);i++)for(const side of [-1,1]){
  const t=i/Math.ceil(len/18),x=a[0]+dx*t+dz/len*(w/2-1)*side,z=a[1]+dz*t-dx/len*(w/2-1)*side;
  box(name+'_Pile_'+i+'_'+side,x,-5,z,1.2,15,1.2,'dark','Docks');
 }
}
const quay=[[-490,-930],[-472,-908],[-450,-898],[-430,-890]];
deck('QuayLanding',[-506,-932],[-490,-930],8);
for(let i=1;i<quay.length;i++)deck('Quay_'+i,quay[i-1],quay[i],10);
deck('BoatDock',[-430,-900],[-370,-900],12);
deck('DockHead',[-376,-918],[-376,-882],12);
box('LighthouseBase',-650,17.9,-1060,16,.8,16,'rock','Landmarks');
function radial(name,cx,cz,r1,r2,y1,y2,col,n=8){
 const p=(r,y,i)=>[cx+r*Math.cos(2*Math.PI*i/n),y,cz+r*Math.sin(2*Math.PI*i/n)];
 for(let i=0;i<n;i++){
  const j=(i+1)%n;
  quad(name+'_'+i,p(r1,y1,i),p(r1,y1,j),p(r2,y2,j),p(r2,y2,i),col,'landmark');
  tri(name+'_Top_'+i,[cx,y2,cz],p(r2,y2,i),p(r2,y2,j),col,'landmark');
 }
}
radial('TowerFoot',-650,-1060,7,6,18.3,21,'dark');
radial('Tower',-650,-1060,6,4,21,40,'cream');
radial('TowerBand',-650,-1060,5.5,5.5,39.8,41,'red');
radial('Lantern',-650,-1060,4.5,4.5,41,47,'light');
radial('LanternRoof',-650,-1060,5.5,.5,47,51,'red');
// A solid faceted arch with an east-west walking opening.
const outer=[[-12,2.8],[-12,12],[-8,20],[0,24],[8,20],[12,12],[12,2.8]];
const opening=[[-5,2.8],[-5,10],[-3.5,14],[0,16],[3.5,14],[5,10],[5,2.8]];
const ap=(p,x)=>[x,p[1],-1015+p[0]];
for(let i=0;i<outer.length-1;i++){
 const j=i+1,a=outer[i],b=outer[j],c=opening[j],d=opening[i];
 for(const x of [-401,-389])quad('ArchFace_'+i+'_'+x,ap(a,x),ap(b,x),ap(c,x),ap(d,x),'rock','arch');
 quad('ArchOuter_'+i,ap(a,-401),ap(b,-401),ap(b,-389),ap(a,-389),'rock','arch');
 quad('ArchInner_'+i,ap(d,-401),ap(c,-401),ap(c,-389),ap(d,-389),'rock','arch');
}
for(const i of [0,6])quad('ArchFoot_'+i,ap(outer[i],-401),ap(opening[i],-401),ap(opening[i],-389),ap(outer[i],-389),'rock','arch');
const manifest={triangles,boxes};
fs.writeFileSync(path.join(__dirname,'studio_lantern_blockout_manifest.json'),JSON.stringify(manifest));
console.log('Generated',triangles.length,'triangles and',boxes.length,'boxes');
