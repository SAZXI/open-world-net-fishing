const assert=require('node:assert/strict');
const E=require('./exposure');
const near=(a,b,tol=1e-12)=>assert.ok(Math.abs(a-b)<tol,`${a} != ${b}`);
for(const fps of [12,24,48])for(const angle of [0,90,180,360])for(const n of [1,8,24,64]){
  const ts=E.times(2,fps,angle,n);
  near(ts.reduce((a,b)=>a+b,0)/n,2);
  if(n>1)near(ts[n-1]-ts[0],angle/360/fps*(1-1/n));
  const top=E.times(2,fps,angle,n,0,1),bottom=E.times(2,fps,angle,n,1,1);
  near(bottom[0]-top[0],1/fps);
}
assert.equal(E.toSrgb(0),0);assert.equal(E.toSrgb(1),255);
assert.ok(E.toSrgb(.5)>128,'Linear light average should be encoded after averaging');
const sharp=E.render(160,90,{time:.18,angle:0,samples:1});
const same=E.render(160,90,{time:.18,angle:0,samples:24});
assert.deepEqual(sharp,same);
const blur=E.render(160,90,{time:.18,angle:180,samples:24});
const rolling=E.render(160,90,{time:.18,angle:180,samples:24,readout:1});
assert.notDeepEqual(sharp,blur);assert.notDeepEqual(blur,rolling);
assert.deepEqual(blur,E.render(160,90,{time:.18,angle:180,samples:24}));
assert.equal(blur.length,160*90*4);
assert.throws(()=>E.times(0,0,180,1));
console.log('Exposure timing, rolling readout, linear-light encoding and deterministic raster checks passed.');
