const assert=require('node:assert/strict');
const J=require('./joint_limits'), P=require('./pose_layers'), M=require('./motion_math');
const rad=d=>d*Math.PI/180, X=d=>P.axis([1,0,0],rad(d)), Z=d=>P.axis([0,0,1],rad(d));
const equivalent=(a,b)=>assert.ok(Math.abs(a.reduce((s,v,i)=>s+v*b[i],0))>1-1e-9);
for(let i=0;i<1000;i++){
  const q=P.multiply(P.axis([1,2,3],i*.031),P.axis([2,-1,1],i*.017));
  const d=J.decompose(q,[0,0,1]);
  equivalent(P.multiply(d.swing,d.twist),q);
  const bounded=J.limit(q,[0,0,1],rad(40),rad(-25),rad(35));
  const check=J.decompose(bounded.rotation,[0,0,1]);
  assert.ok(2*Math.acos(M.clamp(Math.abs(check.swing[3]),0,1))<=rad(40)+1e-7);
  const angle=J.wrap(2*Math.atan2(check.twist[2],check.twist[3]));
  assert.ok(angle>=rad(-25)-1e-7&&angle<=rad(35)+1e-7);
}
const q=P.multiply(X(70),Z(80)), r=J.limit(q,[0,0,1],rad(40),rad(-25),rad(35));
equivalent(r.rotation,P.multiply(X(40),Z(35)));
const singular=J.decompose(X(180),[0,0,1],Z(30));
assert.ok(singular.singular);equivalent(P.multiply(singular.swing,singular.twist),X(180));
const rest=X(20), local=P.multiply(rest,q);
equivalent(J.limitLocal(local,rest,[0,0,1],rad(40),rad(-25),rad(35)).rotation,P.multiply(rest,r.rotation));
assert.throws(()=>J.decompose(q,[0,0,0]));
console.log('Joint limit tests passed.');
