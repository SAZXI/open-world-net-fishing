const assert=require('node:assert/strict');
const M=require('./inertial_transition.js');
const near=(a,b,e=1e-5)=>assert.ok(Math.abs(a-b)<e,a+' versus '+b);
for(const w of [3,7,18]){
  const a=M.old(1),b=M.sample(1,'inertial',w);
  for(let j=0;j<3;j++){near(j===2?M.wrap(a.q[j]-b.q[j]):a.q[j]-b.q[j],0);near(a.v[j],b.v[j]);}
  for(const mode of ['hard','crossfade','inertial']){
    for(let i=1;i<240;i++){
      const t=i/100;
      if(t===1||Math.abs(t-1.55)<.0001)continue;
      const h=1e-6,lo=M.sample(t-h,mode,w),hi=M.sample(t+h,mode,w),v=M.sample(t,mode,w).v;
      for(let j=0;j<3;j++)near((hi.q[j]-lo.q[j])/(2*h),v[j]);
    }
  }
  const end=M.decay(2,-3,w,20);
  near(end.x,0);near(end.v,0);
  const fade=M.sample(1,'crossfade',w);
  for(let j=0;j<3;j++){near(fade.q[j],a.q[j]);near(fade.v[j],a.v[j]);}
}
assert.throws(()=>M.decay(1,0,0,1));
assert.throws(()=>M.sample(-1));
assert.ok(Math.hypot(...M.sample(1,'hard').q.slice(0,2))>.5);
console.log('Inertial transition checks passed.');
