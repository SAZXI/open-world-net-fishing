const assert=require('node:assert/strict'),S=require('./camera_shake.js');
assert.equal(S.sample(.4).strength,0);
assert.equal(S.sample(.5).strength,0);
assert.ok(S.sample(.58).strength>0);
assert.equal(S.sample(.58,{reduced:true}).x,0);
assert.equal(S.sample(.58,{amount:0}).roll,0);
assert.throws(()=>S.sample(1,{frequency:13}));
for(let i=0;i<=1200;i++){
  const t=i/480,a=S.sample(t),b=S.sample((i*2)/960);
  assert.deepEqual(a,b);
  assert.ok(Math.abs(a.x)<=22&&Math.abs(a.y)<=14&&Math.abs(a.roll)<=.035);
}
for(let i=0;i<20;i++){
  const a=S.noise(i-1e-5,11),b=S.noise(i+1e-5,11);
  assert.ok(Math.abs(a-b)<1e-7);
}
assert.ok(S.sample(2.5).strength<S.sample(.58).strength);
console.log('Camera shake checks passed.');
