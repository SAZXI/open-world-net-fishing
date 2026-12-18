const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const crypto=require('node:crypto');
const M=require('./asf_motion.js');
const read=name=>fs.readFileSync(path.join(__dirname,'cmu_07',name));
const hash=b=>crypto.createHash('sha256').update(b).digest('hex');
assert.equal(hash(read('07.asf')),'c29414591d76a34885bff0b04a2666bf9659f869751a2549591c55277cf95b04');
assert.equal(hash(read('07_01.amc')),'3ca8e8b834481c97c32e9dd555f8c9023e33b6c52d93c9d556c83570204bf3f2');
const bones=M.parseSkeleton(read('07.asf').toString()),frames=M.parseMotion(read('07_01.amc').toString(),bones);
assert.equal(bones.length,31);assert.equal(frames.length,316);
const near=(a,b,t=1e-8)=>assert.ok(Math.abs(a-b)<t,a+' != '+b);
const vec=(a,b)=>a.forEach((v,i)=>near(v,b[i]));
vec(M.apply(M.euler([0,0,90]),[1,0,0]),[0,1,0]);
vec(M.apply(M.euler([90,0,0]),[0,1,0]),[0,0,1]);
vec(M.apply(M.euler([0,90,0]),[0,0,1]),[1,0,0]);
// A rotated joint basis maps its local X axis onto world Y.
const synthetic=[{name:'root',parent:null,dir:[0,0,0],length:0,axis:[0,0,0],dof:[]},
  {name:'arm',parent:'root',dir:[0,0,1],length:2,axis:[0,0,90],dof:['rx']}];
const sp=M.pose(synthetic,{channels:{root:[1,2,3,0,0,0],arm:[90]}});
vec(sp.arm.end,[3,2,3]);
const distance=(a,b)=>Math.hypot(...a.map((v,i)=>v-b[i]));
for(const f of frames){
  const p=M.pose(bones,f);
  vec(p.root.start,f.channels.root.slice(0,3));
  for(const b of bones){
    const v=p[b.name],identity=M.mul(v.rotation,M.transpose(v.rotation));
    vec(identity,M.I);
    near(distance(v.start,v.end),Math.hypot(...b.dir)*b.length);
    if(b.parent)vec(v.start,p[b.parent].end);
  }
}
const wrapped=[179,-179].map((x,i)=>({number:i+1,channels:{root:[i,0,0,x,0,0]}}));
const avg=M.smoothFrames(wrapped,1);
near(avg[0].channels.root[3],180);near(avg[1].channels.root[3],180);
near(avg[0].channels.root[0],.5);
const same=M.smoothFrames(frames,0);
for(let i=0;i<frames.length;i+=19){
  const a=M.pose(bones,frames[i]),b=M.pose(bones,same[i]);
  for(const bone of bones)vec(a[bone.name].end,b[bone.name].end);
}
const filtered=M.smoothFrames(frames,4);
let peak=0;
for(let i=0;i<frames.length;i++){
  const a=M.pose(bones,frames[i]),b=M.pose(bones,filtered[i]);
  for(const foot of ['lfoot','rfoot'])peak=Math.max(peak,distance(a[foot].end,b[foot].end));
}
near(peak,.4070969359341078);
console.log('ASF/AMC checks passed. Peak foot difference at radius 4: '+peak.toFixed(3)+' source units.');
