const assert=require('node:assert/strict');
const M=require('./fast_motion.js');
assert.equal(M.frameCount(24),13);
assert.equal(M.frameTime(12,24),.5);
assert.equal(M.pose(0).x,80);
assert.equal(M.pose(.5).x,720);
assert.equal(M.pose(.25).y,110);
assert.throws(()=>M.frameCount(25));
assert.throws(()=>M.frameTime(13,24));
assert.throws(()=>M.shutterTimes(.2,24,1.1));
for(const fps of [12,24,30,60]){
  for(let f=0;f<M.frameCount(fps);f++){
    const t=M.frameTime(f,fps),p=M.pose(t);
    assert.ok(Math.abs(Math.hypot(p.nx,p.ny)-1)<1e-12);
    const times=M.shutterTimes(t,fps,.5);
    assert.ok(times.every(v=>v>=0&&v<=M.duration));
    const ribbon=M.ribbon(M.smearTimes(t,fps,2));
    assert.ok(ribbon.every(v=>Number.isFinite(v.width)&&v.width>=0));
    assert.ok(ribbon[0].width<1e-10&&ribbon.at(-1).width<1e-10);
    assert.equal(ribbon.at(-1).x,p.x);
  }
}
const span=(fps,shutter)=>{const a=M.shutterTimes(.25,fps,shutter);return a.at(-1)-a[0];};
assert.ok(Math.abs(span(12,.5)/span(24,.5)-2)<1e-10);
assert.equal(span(24,0),0);
assert.equal(M.smearTimes(.25,24,0)[0],.25);
console.log('Fast motion checks passed.');
