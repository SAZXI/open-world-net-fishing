const assert=require('node:assert/strict');
const W=require('./root_warp');
const dist=(a,b)=>Math.hypot(...W.sub(a,b));
const near=(a,b,t=1e-8)=>assert.ok(Math.abs(a-b)<t,`${a} != ${b}`);
const target={p:[3,1],yaw:Math.PI/3}, f=W.warp(W.source,target,.2);
near(dist(f(0).p,W.source(0).p),0);near(dist(f(.2).p,W.source(.2).p),0);
near(dist(f(1).p,target.p),0);near(W.wrap(f(1).yaw-target.yaw),0);
const h=1e-4;
for(const u of [.2,1]){
  const a=f(u===1?u-h:u+h), b=W.source(u===1?u-h:u+h), c=f(u), d=W.source(u);
  near(dist(W.sub(a.p,b.p),W.sub(c.p,d.p))/h,0,1e-5);
}
const wrapTarget={p:[2,0],yaw:-Math.PI+.01};
const wrapped=W.warp(()=>({p:[0,0],yaw:Math.PI-.01}),wrapTarget);
near(W.wrap(wrapped(1).yaw-wrapTarget.yaw),0);
const root={p:[.5,.2],yaw:.4}, point=[.7,.6];
const locked=W.lockPoint(root,point,.5,.5);
assert.ok(locked.reachable);near(dist(locked.world,point),0);
assert.equal(W.lockPoint(root,[9,9],.5,.5).reachable,false);
assert.throws(()=>W.warp(W.source,target,1));
console.log('Root warp and contact tests passed.');
