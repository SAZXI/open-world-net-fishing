const assert=require('node:assert/strict');
const {Channel}=require('./ui_motion');
const near=(a,b,tol=1e-8)=>assert.ok(Math.abs(a-b)<tol,`${a} != ${b}`);
for(const mode of ['spring','tween']){
  const c=new Channel({mode});
  c.retarget(1,0);
  const before=c.sample(.11);
  c.retarget(0,.11);
  const after=c.sample(.11);
  near(before.x,after.x);
  if(mode==='spring')near(before.v,after.v);
  else {assert.ok(before.v>0);near(after.v,0)}
  assert.equal(c.sample(10).done,true);near(c.sample(10).x,0);
  c.retarget(1,11);c.setReduced(true,11.04);
  assert.deepEqual(c.sample(11.04),{x:1,v:0,done:true});
  c.retarget(0,11.05);near(c.sample(11.05).x,0);
  c.setReduced(false,11.06);near(c.sample(11.06).x,0);
}
const c=new Channel();c.retarget(1,0);
for(let i=1;i<120;i++){
  const t=i/1000, e=1e-6, s=c.sample(t);
  near((c.sample(t+e).x-c.sample(t-e).x)/(2*e),s.v,1e-5);
}
const coarse=c.sample(.2);
for(let i=0;i<200;i++)c.sample(i/1000);
assert.deepEqual(c.sample(.2),coarse);
for(let i=1;i<=1000;i++){
  const t=i*.007, before=c.sample(t);
  c.retarget(i%2,t);
  const after=c.sample(t);
  near(before.x,after.x);near(before.v,after.v);
  assert.ok(Number.isFinite(after.x)&&Number.isFinite(after.v));
}
console.log('UI motion: derivative, frame independence, 1,000 interruptions, settling and reduced-motion checks passed.');
