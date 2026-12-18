const assert=require('node:assert/strict'),R=require('./root_motion_runtime.js'),F=require('./walk_foot_contacts.js');
const track=R.prepare(require('../blender/animation_study/walk_root_track.json'));
const feet=require('../blender/animation_study/walk_feet_samples.json');
const dist=(a,b)=>Math.hypot(...a.map((v,i)=>v-b[i]));
const free=F.analyze(track,feet,{wall:false}),blocked=F.analyze(track,feet,{wall:true,wallY:-.5});
assert.ok(free.windows.length>0&&blocked.windows.length===free.windows.length);
assert.ok(Math.max(...blocked.windows.map(w=>w.rawDrift))>
  Math.max(...free.windows.map(w=>w.rawDrift))+.2);
for(const study of [free,blocked]){
  for(const f of study.frames)for(const side of ['l','r']){
    const p=f[side];if(!p.contact)continue;
    assert.ok(Math.abs(dist(p.hip,p.knee)-dist(p.hip,p.lockedKnee))<1e-7);
    assert.ok(Math.abs(dist(p.knee,p.ankle)-dist(p.lockedKnee,p.lockedAnkle))<1e-7);
    assert.ok(Math.abs(dist(p.lockedToe,[p.anchor[0],p.anchor[1],p.toe[2]])-p.reachError)<1e-7);
  }
}
assert.ok(blocked.windows.every(w=>w.lockedDrift<1e-6));
const smooth=F.analyze(track,feet,{wallY:-.5,releaseFrames:12,kneeLimits:[5,150]});
assert.ok(F.releaseJump(smooth)<F.releaseJump(blocked)*.1);
for(const f of smooth.frames)for(const side of ['l','r']){
  const p=f[side];if(!p.contact&&!p.recovering)continue;
  const u=p.hip.map((v,i)=>v-p.lockedKnee[i]),v=p.lockedAnkle.map((x,i)=>x-p.lockedKnee[i]);
  const cos=u.reduce((s,x,i)=>s+x*v[i],0)/(Math.hypot(...u)*Math.hypot(...v));
  const flex=180-Math.acos(Math.max(-1,Math.min(1,cos)))*180/Math.PI;
  assert.ok(flex>=5-1e-5&&flex<=150+1e-5);
}
assert.throws(()=>F.analyze(track,feet,{kneeLimits:[150,5]}));
console.log('Foot contact checks passed.',{
  freeMaxDrift:Math.max(...free.windows.map(w=>w.rawDrift)),
  blockedMaxDrift:Math.max(...blocked.windows.map(w=>w.rawDrift)),
  hardReleaseJump:F.releaseJump(blocked),smoothReleaseJump:F.releaseJump(smooth)
});
