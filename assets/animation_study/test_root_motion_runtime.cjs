const assert=require('node:assert/strict');
const R=require('./root_motion_runtime.js'),raw=require('../blender/animation_study/walk_root_track.json');
const track=R.prepare(raw),near=(a,b,t=1e-8)=>Math.abs(a-b)<t;
for(const fps of [24,30,60,120,144]){
  const free=R.simulate(track,{fps});
  for(const f of free.frames){
    assert.ok(near(f.pose.x,f.desired.x)&&near(f.pose.y,f.desired.y)&&near(f.pose.yaw,f.desired.yaw));
  }
  const blocked=R.simulate(track,{fps,wall:true});
  assert.ok(blocked.hits>0);
  assert.ok(blocked.frames.every(f=>f.pose.y>=-1.32-1e-10));
  assert.ok(blocked.frames.at(-1).desired.y < blocked.frames.at(-1).pose.y-.5);
  console.log(fps,'fps final blocked y',blocked.frames.at(-1).pose.y.toFixed(5));
}
const p={x:2,y:-3,yaw:1.2},id=R.compose(p,R.inverse(p));
assert.ok(near(id.x,0)&&near(id.y,0)&&near(id.yaw,0));
assert.throws(()=>R.simulate(track,{wall:true,wallY:0}));
console.log('Root motion runtime checks passed.');
