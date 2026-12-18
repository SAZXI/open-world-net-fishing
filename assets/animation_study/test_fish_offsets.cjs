const assert=require('node:assert/strict');
const {simulate,errorDegrees,xyz,zAngle,flatRemap,simulateFlat}=require('./fish_offset_study');
const {axis}=require('./pose_layers');
const max=(rows,i)=>Math.max(...rows.map(r=>r.errors[i]));
const nearZero=n=>assert.ok(n<0.00001,`expected zero, got ${n}`);
for(const i of [0,1,2])nearZero(max(simulate({stride:1}),i));
const throttled=simulate({stride:4});
assert.ok(max(throttled,0)>5);
nearZero(max(throttled,1));nearZero(max(throttled,2));
for(const clip of ['none','unkeyed']){
  const rows=simulate({clip,stride:1});
  assert.ok(max(rows,0)>30);assert.ok(max(rows,1)>30);nearZero(max(rows,2));
}
const varying=simulate({stride:4,vary:true});
assert.ok(max(varying,1)>1);nearZero(max(varying,2));
nearZero(errorDegrees(axis([0,0,1],0),[0,0,0,-1]));
for(let i=0;i<100;i++){
  const z=-1+i*.02,q=xyz(.3*Math.sin(i),.2*Math.cos(i),z);
  assert.ok(Math.abs(zAngle(q)-z)<1e-10);
}
const flat=simulateFlat({stride:4});
assert.ok(max(flat,0)>15);nearZero(max(flat,1));nearZero(max(flat,2));
const unkeyed=simulateFlat({clip:'unkeyed'});
assert.ok(max(unkeyed,1)>8);nearZero(max(unkeyed,2));
const varyingFlat=simulateFlat({stride:4,vary:true});
assert.ok(max(varyingFlat,1)>4);nearZero(max(varyingFlat,2));
nearZero(max(simulateFlat({stride:1}),0));
console.log('Fish offset tests passed.');
