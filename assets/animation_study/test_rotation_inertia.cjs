const assert=require('node:assert/strict');
const R=require('./rotation_inertia.js');
const near=(a,b,e=1e-6)=>assert.ok(R.norm(R.sub(a,b))<e,JSON.stringify([a,b]));
for(const r of [[0,0,0],[1e-8,2e-8,0],[.3,-.5,.8],[2.9,0,0]]){
  near(R.log(R.exp(r)),r);
  const v=[.4,-.8,1.2];
  near(R.inverseJacobian(r,R.jacobian(r,v)),v);
}
const old=R.motion(0,'old'),start=R.sample(0,'exact');
near(R.log(R.mul(start.q,R.inverse(old.q))),[0,0,0]);
near(start.omega,old.omega);
assert.ok(R.norm(R.sub(R.sample(0,'naive').omega,old.omega))>.1);
for(const rate of [3,7,18]){
  for(const mode of ['hard','naive','exact']){
    for(let i=1;i<=150;i++){
      const t=i/100,h=1e-6;
      const a=R.sample(t-h,mode,rate),b=R.sample(t+h,mode,rate);
      const numerical=R.scale(R.log(R.mul(b.q,R.inverse(a.q))),1/(2*h));
      near(numerical,R.sample(t,mode,rate).omega,2e-6);
    }
  }
  const final=R.sample(12,'exact',rate),target=R.motion(12,'next');
  near(R.log(R.mul(final.q,R.inverse(target.q))),[0,0,0]);
  near(final.omega,target.omega);
}
console.log('3D rotational inertia checks passed.');
