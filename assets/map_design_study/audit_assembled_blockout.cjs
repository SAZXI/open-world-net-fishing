const fs=require('node:fs'),path=require('node:path');
const read=n=>JSON.parse(fs.readFileSync(path.join(__dirname,n),'utf8'));
const sunny=read('studio_sunny_blockout_manifest.json'),harbor=read('studio_lantern_blockout_manifest.json'),outer=read('studio_outer_blockout_manifest.json');
function ground(ts,x,z){
 let y=-Infinity;
 for(const {points:[a,b,c]} of ts){
  const d=(b[2]-c[2])*(a[0]-c[0])+(c[0]-b[0])*(a[2]-c[2]);
  if(Math.abs(d)<1e-8)continue;
  const u=((b[2]-c[2])*(x-c[0])+(c[0]-b[0])*(z-c[2]))/d;
  const v=((c[2]-a[2])*(x-c[0])+(a[0]-c[0])*(z-c[2]))/d;
  if(u>=-1e-7&&v>=-1e-7&&u+v<=1.0000001)y=Math.max(y,u*a[1]+v*b[1]+(1-u-v)*c[1]);
 }
 return y;
}
const checks=[];
for(const [region,m,land] of [
 ['Sunny',sunny,sunny.triangles],
 ['Harbor',harbor,harbor.triangles.filter(t=>t.kind==='land')],
 ['Outer',outer,outer.triangles]
]){
 for(const b of m.boxes.filter(b=>/ShopPad$/.test(b.name))){
  let min=Infinity,max=-Infinity,unsupported=0,protruding=0;
  const [x,y,z]=b.position,[w,h,d]=b.size;
  for(let i=0;i<=20;i++)for(let j=0;j<=20;j++){
   const g=ground(land,x-w/2+w*i/20,z-d/2+d*j/20);
   min=Math.min(min,g);max=Math.max(max,g);
   if(g<y-h/2-1)unsupported++;
   if(g>y+h/2+.1)protruding++;
  }
  checks.push({region,shop:b.name,minGround:Number.isFinite(min)?+min.toFixed(2):null,maxGround:+max.toFixed(2),unsupported,protruding});
 }
}
const report={shopChecks:checks,scope:'Planar sampled ground beneath shop pads; runtime access remains untested'};
fs.writeFileSync(path.join(__dirname,'assembled_blockout_audit.json'),JSON.stringify(report,null,2)+'\n');
console.log(report);
