const fs=require('node:fs'),path=require('node:path');
const {regions,inside}=require('./build_outer_regions_proposal.cjs');
const triangles=[],boxes=[];
const palette={sand:[204,174,115],grass:[104,146,93],rock:[99,111,108],dark:[70,88,94],wood:[157,110,68],path:[217,194,141],roof:[170,89,60]};
function tri(name,a,b,c,color){triangles.push({name,points:[a,b,c],color:palette[color]})}
function quad(n,a,b,c,d,col){tri(n+'a',a,b,c,col);tri(n+'b',a,c,d,col)}
function box(name,position,size,color,yaw=0){boxes.push({name,position,size,color:palette[color],yaw})}
const cross=(a,b,c)=>(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);
function ears(poly){
 let p=poly.slice(),out=[];
 if(p.reduce((s,a,i)=>{let b=p[(i+1)%p.length];return s+a[0]*b[1]-b[0]*a[1]},0)<0)p.reverse();
 while(p.length>3){let found=false;
 for(let i=0;i<p.length;i++){let a=p[(i+p.length-1)%p.length],b=p[i],c=p[(i+1)%p.length];
 if(cross(a,b,c)<=1e-7)continue;
 if(p.some(q=>q!==a&&q!==b&&q!==c&&cross(a,b,q)>=-1e-7&&cross(b,c,q)>=-1e-7&&cross(c,a,q)>=-1e-7))continue;
 out.push([a,b,c]);p.splice(i,1);found=true;break}
 if(!found)throw Error('Invalid polygon')}
 out.push(p);return out
}
for(const r of regions){
 const [cx,cz]=r.center,pre=r.name.replaceAll(' ','');
 const world=([x,z],y)=>[cx+x,y,cz+z];
 if(r.name!=='Sunken Reach'){
  // The broken ring is concave. Ear clipping preserves its open inlet.
  for(const [i,t] of ears(r.coast).entries())tri(pre+'_Land_'+i,...t.map(p=>world(p,2.8)),r.name==='Deep Rift'?'rock':'grass');
  for(let i=0;i<r.coast.length;i++){
   let a=r.coast[i],b=r.coast[(i+1)%r.coast.length];
   quad(pre+'_Shore_'+i,world(a,-18),world(b,-18),world(b,2.8),world(a,2.8),'sand');
  }
 }else{
  // A single dominant column with irregular radial ribs and a fractured crown.
  let seed=4187;const rand=()=>((seed=(1664525*seed+1013904223)>>>0)/4294967296);
  function mass(name,x,z,levels,n,sx,sz,leanX=0,leanZ=0,flatTop=false){
   const ribs=Array.from({length:n},()=>.86+rand()*.25);
   const rings=levels.map(([y,rad],j)=>ribs.map((rib,i)=>{
    const t=j/(levels.length-1),a=2*Math.PI*i/n+.05*t;
    const variation=(rand()-.5)*Math.min(rad*.2,5);
    return [cx+x+leanX*t+Math.cos(a)*rad*rib*sx,y+(flatTop&&j===levels.length-1?0:variation),cz+z+leanZ*t+Math.sin(a)*rad*rib*sz]
   }));
   for(let j=0;j<rings.length-1;j++)for(let i=0;i<n;i++){
    let k=(i+1)%n;
    quad(pre+'_'+name+'_'+j+'_'+i,rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i],j<2?'dark':'rock')
   }
   let top=rings.at(-1),tip=[cx+x+leanX,levels.at(-1)[0],cz+z+leanZ];
   for(let i=0;i<n;i++)tri(pre+'_'+name+'_Cap_'+i,top[i],top[(i+1)%n],tip,'rock')
  }
  mass('Apron',0,0,[[-95,150],[-45,120],[-20,90],[-6,70]],20,1.1,.94);
  mass('Column',-5,0,[[-20,72],[12,59],[50,48],[95,40],[145,35],[195,29],[230,21],[254,9]],18,.92,1.1,-24,8);
  for(const [i,[x,z,y,r,h,dx,dz]] of [
   [-44,-16,-30,34,105,-11,2],[37,20,-30,37,92,10,5],[-22,40,-25,29,86,-4,8],
   [24,-34,-24,26,78,4,-9],[-31,-7,168,19,112,-9,2],[0,2,183,17,100,7,-3],
   [-23,20,195,17,116,-7,5],[-8,-16,207,13,89,3,-4],[-35,12,221,11,94,-5,1]
  ].entries())mass('Spur_'+i,x,z,[[y,r],[y+h*.4,r*.72],[y+h*.75,r*.4],[y+h,r*.06]],8,.88,1.05,dx,dz);
  mass('Landing',50,70,[[-24,40],[-6,35],[2.8,30]],12,1,1,0,0,true);
 }
 const [sx,sz]=r.shop,sz0=cz+sz,sx0=cx+sx,pad=r.pad||36;
 box(pre+'_ShopPad',[sx0,2.65,sz0],[pad,.7,pad],'path');
 box(pre+'_ShopMass',[sx0,6.5,sz0],[pad*.65,7,pad*.55],'wood');
 box(pre+'_Roof',[sx0,10.4,sz0],[pad*.75,1,pad*.65],'roof');
}
// Landing decks sit at Y 3. Dock approaches remain open to the east.
for(const [name,x,z,w,d,shoreX] of [['DriftshoreDock',650,-1580,12,48,590],['DeepRiftDock',-635,-2700,12,36,-600],['SunkenReachDock',910,-3680,12,48,850]]){
 box(name,[x,2.65,z],[w,.7,d],'wood');
 box(name+'_Gangway',[(x+shoreX)/2,2.65,z],[Math.abs(x-shoreX)+8,.7,8],'wood');
 for(let i=0;i<3;i++)for(let side of [-1,1])
  box(name+'_Pile_'+i+'_'+side,[x+side*5,-5,z-d/2+2+i*(d-4)/2],[1.2,15,1.2],'dark')
}
fs.writeFileSync(path.join(__dirname,'studio_outer_blockout_manifest.json'),JSON.stringify({triangles,boxes}));
console.log(triangles.length+' triangles, '+boxes.length+' boxes');
