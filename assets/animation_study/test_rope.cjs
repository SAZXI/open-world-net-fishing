const assert=require('node:assert/strict');
const R=require('./rope.js');
const near=(a,b,t=1e-8)=>assert.ok(Math.abs(a-b)<t,a+' != '+b);
const frames=R.bake(),again=R.bake();
assert.deepEqual(frames,again);
assert.equal(frames.length,361);
let contacts=0;
for(const f of frames){
  const pins=R.anchors(f.time);
  for(let k=0;k<2;k++){
    near(f.points[0][k],pins[0][k]);near(f.points.at(-1)[k],pins[1][k]);
  }
  assert.ok(f.points.flat().every(Number.isFinite));
  assert.ok(f.tension.every(x=>Number.isFinite(x)&&x>=0));
  for(const [x,y] of f.points){
    assert.ok(y>=R.defaults.radius-1e-9);
    assert.ok(Math.hypot(x-R.obstacle.x,y-R.obstacle.y)>=R.obstacle.radius+R.defaults.radius-1e-9);
    if(Math.abs(Math.hypot(x-R.obstacle.x,y-R.obstacle.y)-R.obstacle.radius-R.defaults.radius)<1e-7)contacts++;
  }
}
assert.ok(contacts>0);
const low=R.bake({substeps:1,iterations:2});
const peak=f=>Math.max(...f.map(s=>s.maxStretch));
assert.ok(peak(frames)<.02);
assert.ok(peak(low)>peak(frames)*5);
assert.ok(R.bake({wind:3}).some((f,i)=>Math.abs(f.points[12][0]-frames[i].points[12][0])>.01));
assert.throws(()=>R.create({length:1}));
assert.throws(()=>R.create({stiffness:0}));
assert.throws(()=>R.create().step(0));
console.log('Rope checks passed. Peak stretch reference '+(100*peak(frames)).toFixed(2)+'%, low solver '+(100*peak(low)).toFixed(2)+'%.');
