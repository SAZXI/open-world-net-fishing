const assert=require('node:assert/strict');
const P=require('./pose_layers'), M=require('./motion_math');
const X=a=>P.axis([1,0,0],a), Y=a=>P.axis([0,1,0],a), Z=a=>P.axis([0,0,1],a);
const angular=(a,b)=>2*Math.acos(Math.min(1,Math.abs(a.reduce((s,v,i)=>s+v*b[i],0))));
const same=(a,b)=>assert.ok(angular(a,b)<1e-7,`Rotation mismatch ${angular(a,b)}`);
const base={armR:Y(.7),head:Z(.2)}, ref={armR:X(.3)}, layer={armR:P.multiply(X(.3),Z(1))};
const mask={armR:1};
const zero=P.apply(base,layer,ref,mask,0);
same(zero.armR,base.armR);same(zero.head,base.head);
const result=P.apply(base,layer,ref,mask,1);
same(result.armR,P.multiply(Y(.7),Z(1)));same(result.head,base.head);
same(P.apply(ref,layer,ref,mask,1).armR,layer.armR);
const reversed=P.apply(base,layer,ref,mask,1,true);
assert.ok(angular(result.armR,reversed.armR)>.5);
const half=P.apply(base,layer,ref,mask,.5);
same(half.armR,P.multiply(Y(.7),Z(.5)));
const neg=Object.fromEntries(Object.entries(layer).map(([k,q])=>[k,q.map(v=>-v)]));
same(P.apply(base,neg,ref,mask,1).armR,result.armR);
let samples=0;
for(let i=0;i<600;i++){
  const e=P.example(i/60,Math.sin(i/60));
  const pose=P.apply(e.base,e.layer,e.reference,e.mask,(i%101)/100);
  const fk=P.forward(pose);
  for(const j of P.rig){
    const s=fk[j.name];
    assert.ok(Math.abs(Math.hypot(...s.tip.map((v,k)=>v-s.origin[k]))-Math.hypot(...j.tip))<1e-10);
    if(j.parent){
      const parent=fk[j.parent], off=M.quatRotate(parent.rotation,j.offset);
      assert.ok(Math.hypot(...s.origin.map((v,k)=>v-parent.origin[k]-off[k]))<1e-10);
    }
    samples++;
  }
}
console.log(`${samples} joint poses verified. Mask, reference, weight, quaternion sign and multiplication order passed.`);
