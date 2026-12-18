const assert = require('node:assert/strict');
const gait = require('./gait.js');
const dist = (a,b) => Math.hypot(a[0]-b[0],a[1]-b[1]);
const near = (a,b,tol=1e-8) => assert.ok(Math.abs(a-b)<tol, `${a} != ${b}`);
let maxError=0, maxLockError=0, samples=0;
for (const speed of [0, 0.4, 0.8, 1.25]) {
  for (let i=-240; i<=720; i++) {
    const t=i/120, pose=gait.sample(t,{speed});
    for (const leg of pose.legs) {
      assert.ok(leg.reachable, `Unreachable at ${t}, speed ${speed}`);
      near(dist(pose.hip,leg.knee),gait.defaults.upper);
      near(dist(leg.knee,leg.foot),gait.defaults.lower);
      maxError=Math.max(maxError,leg.error);
      if (leg.planted) {
        const next=gait.sample(t+1e-5,{speed}).legs.find(l => l.planted && Math.abs(l.anchor-leg.anchor)<1e-8);
        if (next) {
          maxLockError=Math.max(maxLockError,dist(leg.target,next.target));
          // In a moving deck the same local point travels with the deck.
          const world=gait.deckTransform(leg.target,t,true);
          const worldNext=gait.deckTransform(next.target,t+1e-5,true);
          const expected=gait.deckTransform(leg.target,t+1e-5,true);
          near(dist(worldNext,expected),0);
          assert.ok(Number.isFinite(dist(world,worldNext)));
        }
      }
      samples++;
    }
  }
}
for (const offset of [0,0.5]) {
  for (const cycle of [-2,0,2]) {
    for (const phase of [0,gait.defaults.stance]) {
      const t=(cycle+phase-offset)*gait.defaults.period;
      const side=offset===0?0:1;
      const before=gait.sample(t-1e-6).legs[side].target;
      const after=gait.sample(t+1e-6).legs[side].target;
      assert.ok(dist(before,after)<1e-8, `Discontinuous target at ${t}`);
    }
  }
}
const unreachable=gait.solveLeg([0,0],[2,0],0.48,0.48);
assert.equal(unreachable.reachable,false);
near(unreachable.error,1.04,2e-8);
console.log(`${samples} leg samples, max IK error ${maxError.toExponential(2)}, max planted drift ${maxLockError.toExponential(2)}; boundary and unreachable tests passed.`);
