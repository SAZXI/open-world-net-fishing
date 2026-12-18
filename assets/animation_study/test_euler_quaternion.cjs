const assert=require('node:assert/strict'),E=require('./euler_quaternion.js');
const near=(a,b,t=1e-8)=>assert.ok(Math.abs(a-b)<t,a+' != '+b);
for(const order of E.orders)for(const middle of [-90,90]){
  const pair=E.example('lock',order,middle,120);
  near(E.distance(E.quaternion(pair.start,order),E.quaternion(pair.end,order)),0);
  for(let i=0;i<=20;i++){
    const p=E.sample(pair,order,i/20);
    near(p.axisAlignment,1);near(p.difference,0);
  }
}
for(const order of E.orders){
  const wrap=E.sample(E.example('wrap',order),order,.5);
  near(wrap.difference,Math.PI);
  const spin=E.sample(E.example('spin',order),order,.5);
  near(spin.difference,Math.PI);
  const nearLock=E.sample(E.example('lock',order,89,90),order,.5);
  assert.ok(nearLock.axisAlignment<1&&nearLock.axisAlignment>.999);
}
const q=E.quaternion([.3,.7,-.2],'XYZ');
near(E.distance(q,E.slerp(q,q.map(v=>-v),.5)),0);
assert.ok(E.distance(q,E.quaternion([.3,.7,-.2],'ZYX'))>.05);
assert.throws(()=>E.quaternion([0,0,0],'XXY'));
console.log('Euler and quaternion checks passed for all six orders.');
