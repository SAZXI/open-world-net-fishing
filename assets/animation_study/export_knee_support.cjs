const fs=require('node:fs'),path=require('node:path');
const M=require('./double_support.js'),K=require('./knee_limited_support.js');
const rad=d=>d*Math.PI/180;
const legs=[[.48,.46,15,120],[.4,.38,10,120]];
const ranges=legs.map(([a,b,lo,hi])=>K.range(a,b,rad(lo),rad(hi)));
function solve(t){
  const e=M.example(t,.65);
  const desired=[.22*Math.sin(2*Math.PI*t),.59+.32*Math.cos(2*Math.PI*t),0];
  const outer=M.project(desired,e.centers,ranges.map(r=>r[1]));
  const limited=K.project(desired,e.centers,ranges);
  if(!outer.feasible||!limited.feasible)throw Error('Infeasible frame '+i);
  return {desired,reach:outer.position,limited:limited.position};
}
const frames=Array.from({length:61},(_,i)=>solve(i/60));
const dense=Array.from({length:241},(_,i)=>solve(i/240).limited);
const data={legs,ranges,feet:M.example(0,.65).feet,offsets:M.example(0,.65).offsets,frames,dense};
const out=path.join(__dirname,'../blender/animation_study/knee_support_cache.json');
fs.writeFileSync(out,JSON.stringify(data,null,2));
console.log('Wrote '+out);
