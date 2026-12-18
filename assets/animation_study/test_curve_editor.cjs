const assert=require('node:assert/strict'),C=require('./curve_editor.js');
const near=(a,b,t=1e-7)=>assert.ok(Math.abs(a-b)<t,a+' != '+b);
const free=C.preset('overshoot'),clamped=C.preset('clamped');
near(C.extrema(free).overshoot,.3022628630017943);
near(C.extrema(clamped).overshoot,0);
for(const keys of [free,clamped])for(const mode of ['bezier','linear','constant']){
  for(const k of keys)near(C.sample(keys,k.t,mode).value,k.v);
  const limits=C.extrema(keys,mode);
  for(let i=1;i<1800;i++){
    const t=i/1000,s=C.sample(keys,t,mode);
    assert.ok(s.value>=limits.min-1e-9&&s.value<=limits.max+1e-9);
    if(mode!=='constant'&&keys.every(k=>Math.abs(k.t-t)>1e-4)){
      const dt=1e-6,fd=(C.sample(keys,t+dt,mode).value-C.sample(keys,t-dt,mode).value)/(2*dt);
      near(s.velocity,fd,2e-5);
    }
  }
}
near(C.sample(clamped,.85,'linear').value,1.25);
near(C.sample(clamped,.85,'constant').value,1.25);
assert.throws(()=>C.sample(free,NaN));
console.log('Curve checks passed. Free-handle overshoot '+C.extrema(free).overshoot.toFixed(3)+' m.');
