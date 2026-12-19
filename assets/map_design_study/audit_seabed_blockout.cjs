const fs=require('node:fs'),path=require('node:path');
const {points,route,alternate}=require('./build_redesign_blueprint.cjs');
const ts=JSON.parse(fs.readFileSync(path.join(__dirname,'studio_seabed_manifest.json'),'utf8'));
function floor(x,z){
 for(const {points:[a,b,c]} of ts){
  if(x<Math.min(a[0],b[0],c[0])-.001||x>Math.max(a[0],b[0],c[0])+.001||z<Math.min(a[2],b[2],c[2])-.001||z>Math.max(a[2],b[2],c[2])+.001)continue;
  const d=(b[2]-c[2])*(a[0]-c[0])+(c[0]-b[0])*(a[2]-c[2]);
  const u=((b[2]-c[2])*(x-c[0])+(c[0]-b[0])*(z-c[2]))/d;
  const v=((c[2]-a[2])*(x-c[0])+(a[0]-c[0])*(z-c[2]))/d;
  if(u>=-1e-6&&v>=-1e-6&&u+v<=1.000001)return u*a[1]+v*b[1]+(1-u-v)*c[1];
 }
 throw Error('Uncovered '+[x,z]);
}
module.exports={floor};
if(require.main===module) {
const routes=[...route,...alternate].map(([a,b])=>{
 let highest=-Infinity,lowest=Infinity;
 for(let i=0;i<=100;i++){
  let t=i/100,p=points[a].map((v,k)=>v+(points[b][k]-v)*t),y=floor(...p);
  highest=Math.max(highest,y);lowest=Math.min(lowest,y);
 }
 return {segment:a+'–'+b,shallowestY:+highest.toFixed(2),deepestY:+lowest.toFixed(2)};
});
const docks=[['Sunny',300,-571],['Harbor',-350,-900],['Driftshore',650,-1580],['DeepRift',-635,-2700],['Sunken',910,-3680]]
 .map(([name,x,z])=>({name,y:+floor(x,z).toFixed(2)}));
const report={triangles:ts.length,routes,docks,scope:'Sampled interpolated floor; no live boat or fish tests'};
fs.writeFileSync(path.join(__dirname,'studio_seabed_depth_audit.json'),JSON.stringify(report,null,2)+'\n');
console.log(report);
}
