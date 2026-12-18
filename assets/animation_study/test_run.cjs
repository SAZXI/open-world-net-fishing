const assert = require('node:assert/strict');
const g = require('./gait');
const o = g.runDefaults, step = o.period/2, contact = o.stance*o.period;
const h = t => g.runSample(t).height;
const eps = 1e-5;
let count=0, airborne=0, maxError=0;
for (let i=-1200;i<=2400;i++) {
  const t=i/600, p=g.runSample(t);
  if(p.airborne){airborne++;assert.ok(p.legs.every(l=>!l.planted));}
  else assert.equal(p.legs.filter(l=>l.planted).length,1);
  for(const l of p.legs){
    assert.ok(l.reachable,`Unreachable at ${t}`);
    maxError=Math.max(maxError,l.error);
    assert.ok(Math.abs(Math.hypot(p.hip[0]-l.knee[0],p.hip[1]-l.knee[1])-o.upper)<1e-8);
    assert.ok(Math.abs(Math.hypot(l.foot[0]-l.knee[0],l.foot[1]-l.knee[1])-o.lower)<1e-8);
  }
  const phase=((t%step)+step)%step;
  if(phase>contact+2*eps && phase<step-2*eps){
    const acceleration=(h(t+eps)-2*h(t)+h(t-eps))/(eps*eps);
    assert.ok(Math.abs(acceleration+o.gravity)<1e-4,`Flight acceleration ${acceleration}`);
  }
  count++;
}
for(let k=-3;k<=3;k++) for(const boundary of [k*step,k*step+contact]){
  const left=(h(boundary)-h(boundary-eps))/eps;
  const right=(h(boundary+eps)-h(boundary))/eps;
  assert.ok(Math.abs(left-right)<0.001,`Velocity jump at ${boundary}: ${left}, ${right}`);
}
assert.ok(airborne>0);
assert.throws(()=>g.runSample(0,{stance:0.5}),RangeError);
console.log(`${count} running samples, ${airborne} flight samples, max IK error ${maxError.toExponential(2)}. Flight gravity and velocity continuity passed.`);
