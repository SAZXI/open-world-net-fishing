const fs=require('node:fs'),path=require('node:path');
const {points,route,alternate}=require('./build_redesign_blueprint.cjs');
const {floor}=require('./audit_seabed_blockout.cjs');
const {segDist,polyDist}=require('./build_seabed_proposal.cjs');
const {coast:sunny}=require('./build_sunny_spatial_proposal.cjs');
const {coast:harbor}=require('./build_lantern_harbor_proposal.cjs');
const {regions}=require('./build_outer_regions_proposal.cjs');
const coasts=[sunny,harbor,...regions.slice(0,2).map(r=>r.coast.map(([x,z])=>[x+r.center[0],z+r.center[1]]))];
const docks=[[300,-565],[-376,-900],[650,-1580],[-635,-2700],[910,-3680]];
const targets=[
 ['Sunny',-200,-430,'sand'],['Sunny',680,-420,'reef'],
 ['Harbor',-690,-850,'reef'],['Harbor',-510,-1080,'sand'],
 ['Driftshore',270,-1700,'reef'],['Driftshore',590,-1740,'sand'],['Driftshore',500,-1460,'reef'],
 ['Bluewide',1700,-1500,'sand'],['Bluewide',2100,-1900,'ridge'],
 ['DeepRift',-680,-2770,'reef'],['DeepRift',-440,-2790,'sand'],
 ['Sunken',620,-3820,'ridge'],['Sunken',970,-3810,'reef']
];
const sites=[];
for(const [region,tx,tz,kind] of targets){
 let candidates=[];
 for(let dx=-100;dx<=100;dx+=10)for(let dz=-100;dz<=100;dz+=10){
  const x=tx+dx,z=tz+dz,p=[x,z];
  if(coasts.some(c=>polyDist(p,c)<25)||docks.some(d=>Math.hypot(x-d[0],z-d[1])<65))continue;
  if([...route,...alternate].some(([a,b])=>segDist(p,points[a],points[b])<60))continue;
  if(sites.some(s=>Math.hypot(x-s.x,z-s.z)<120))continue;
  const y=floor(x,z);
  if(y> -9||y< -88)continue;
  const samples=[floor(x-14,z),floor(x+14,z),floor(x,z-14),floor(x,z+14),y];
  const relief=Math.max(...samples)-Math.min(...samples);
  if(relief>7)continue;
  candidates.push({region,x,z,y:+y.toFixed(2),kind,relief:+relief.toFixed(2),score:Math.hypot(dx,dz)+relief*3});
 }
 candidates.sort((a,b)=>a.score-b.score);
 if(!candidates.length)throw Error('No stable site for '+region+' '+[tx,tz]);
 const {score,...site}=candidates[0];sites.push(site);
}
for(const s of sites) s.grid=Array.from({length:9},(_,j)=>Array.from({length:9},(_,i)=>+floor(s.x-20+i*5,s.z-20+j*5).toFixed(3)));
fs.writeFileSync(path.join(__dirname,'underwater_art_sites.json'),JSON.stringify(sites,null,2)+'\n');
console.log(sites);
