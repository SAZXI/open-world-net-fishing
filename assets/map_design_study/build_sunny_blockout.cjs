const fs = require('node:fs');
const path = require('node:path');
const {coast, plots} = require('./build_sunny_spatial_proposal.cjs');
const triangles = [], boxes = [];
const colors = {
  sand:[212,181,119], grass:[103,151,98], rock:[86,121,82],
  wood:[158,111,69], path:[218,194,140], plot:[135,164,105],
  pool:[62,158,169], future:[164,186,127], cabin:[175,143,93],
  shop:[186,126,75], dark:[84,72,56], trim:[226,203,143]
};
const xyz = (p,y)=>[p[0],y,p[1]];
const tri = (name,a,b,c,color)=>triangles.push({name,points:[a,b,c],color:colors[color]});
function area(p){return p.reduce((s,a,i)=>{const b=p[(i+1)%p.length];return s+a[0]*b[1]-b[0]*a[1]},0)}
function cross(a,b,c){return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])}
function contains(p,a,b,c){return cross(a,b,p)>=-1e-8&&cross(b,c,p)>=-1e-8&&cross(c,a,p)>=-1e-8}
function triangulate(poly) {
  const p=poly.slice(); if(area(p)<0)p.reverse();
  const out=[];
  while(p.length>3){
    let found=false;
    for(let i=0;i<p.length;i++){
      const a=p[(i+p.length-1)%p.length],b=p[i],c=p[(i+1)%p.length];
      if(cross(a,b,c)<=1e-8)continue;
      if(p.some(q=>q!==a&&q!==b&&q!==c&&contains(q,a,b,c)))continue;
      out.push([a,b,c]);p.splice(i,1);found=true;break;
    }
    if(!found)throw Error('Polygon triangulation failed');
  }
  out.push(p);return out;
}
function box(name,x,y,z,w,h,d,color,extra={}) {
  boxes.push({name,position:[x,y,z],size:[w,h,d],color:colors[color],...extra});
}
function flat(name,p,q,r,y,col){tri(name,xyz(p,y),xyz(q,y),xyz(r,y),col)}
const inner=coast.map(([x,z])=>[250+(x-250)*.95,-270+(z+270)*.88]);
for(const [i,a] of coast.entries()){
  const j=(i+1)%coast.length,b=coast[j],c=inner[j],d=inner[i];
  tri('Beach_'+i+'a',xyz(a,1.4),xyz(b,1.4),xyz(c,2.8),'sand');
  tri('Beach_'+i+'b',xyz(a,1.4),xyz(c,2.8),xyz(d,2.8),'sand');
  const dx=b[0]-a[0],dz=b[1]-a[1],len=Math.hypot(dx,dz);
  box('ShoreWall_'+i,(a[0]+b[0])/2,-8.3,(a[1]+b[1])/2,.6,19.4,len,'sand',{yaw:Math.atan2(dx,dz)});
}
for(const [i,t] of triangulate(inner).entries()) flat('Grass_'+i,...t,2.8,'grass');
// A low, faceted ridge south of the arrival area.
const ridge=[[220,-204],[246,-215],[295,-212],[326,-194],[325,-157],[299,-125],[263,-147],[229,-172]];
const mid=[[236,-196],[254,-204],[289,-199],[311,-185],[307,-161],[293,-143],[263,-161],[244,-177]];
for(let i=0;i<ridge.length;i++){
  const j=(i+1)%ridge.length, h=11+(i%3)*2, hh=11+(j%3)*2;
  tri('Ridge_'+i+'a',xyz(ridge[i],2.82),xyz(ridge[j],2.82),xyz(mid[j],hh),'rock');
  tri('Ridge_'+i+'b',xyz(ridge[i],2.82),xyz(mid[j],hh),xyz(mid[i],h),'rock');
  tri('Ridge_'+i+'c',xyz(mid[i],h),xyz(mid[j],hh),[274,22,-183],'rock');
}
function pathSegment(name,a,b,width){
  const dx=b[0]-a[0],dz=b[1]-a[1];
  box(name,(a[0]+b[0])/2,2.86,(a[1]+b[1])/2,width,.1,Math.hypot(dx,dz),'path',{yaw:Math.atan2(dx,dz)});
}
const paths=[
  [[-177,-237],[90,-237],12],[[410,-237],[677,-237],12],
  [[90,-237],[200,-237],12],[[200,-237],[300,-340],12],
  [[410,-237],[350,-237],12],[[350,-237],[350,-350],12],
  [[300,-340],[300,-465],16],[[300,-370],[360,-420],12],
  [[360,-420],[480,-470],10],[[258,-315],[300,-315],10],
  [[300,-340],[350,-350],12]
];
paths.forEach(([a,b,w],i)=>pathSegment('Promenade_'+i,a,b,w));
plots.forEach(([x,z],i)=>{
  const rear=z===-182, sign=rear?-1:1, prefix='Plot_'+String(i+1).padStart(2,'0');
  box(prefix+'_Pad',x,2.65,z,80,.7,80,'plot');
  for(let row=0;row<2;row++)for(let col=0;col<3;col++){
    const local=-24+row*17;
    box(prefix+'_'+(row?'Future':'Showcase')+'_'+(col+1),x-22+col*17,3.04,z+sign*local,12,.12,12,row?'future':'pool');
  }
  box(prefix+'_CabinReserve',x-4.5,3.04,z+sign*17.5,35,.12,25,'cabin');
  box(prefix+'_Entry',x+30,3.04,z+sign*18,7,.12,44,'path');
  pathSegment(prefix+'_Access',[x+30,z+sign*40],[x+30,-237],8);
});
box('ShopPad',360,2.65,-420,36,.7,36,'path');
box('ShopMass',360,7,-420,24,8,20,'shop');
box('ShopRoof',360,11.5,-420,27,1,23,'dark');
box('RecordPad',258,2.65,-315,18,.7,12,'path');
box('RecordBoard',258,6,-315,14,6,.8,'dark');
box('SpawnMarker',300,3.02,-340,10,.16,10,'trim');
function dock(name,x,z,w,d){
  box(name+'_Deck',x,2.65,z,w,.7,d,'wood');
  const count=Math.max(2,Math.ceil(d/22));
  for(let i=0;i<count;i++)for(const side of [-1,1]){
    const zz=z-d/2+2+(d-4)*i/(count-1);
    box(name+'_Pile_'+i+'_'+side,x+side*(w/2-1),-5,zz,1.2,15,1.2,'dark');
  }
}
dock('FishingPier',300,-510,12,110);
dock('FishingHead',300,-571,36,12);
dock('BoatDock',480,-499.5,12,55);
dock('BoatHead',480,-533,36,12);
const manifest={triangles,boxes};
fs.writeFileSync(path.join(__dirname,'studio_sunny_blockout_manifest.json'),JSON.stringify(manifest));
console.log( 'Generated',triangles.length,'triangles and',boxes.length,'boxes');
