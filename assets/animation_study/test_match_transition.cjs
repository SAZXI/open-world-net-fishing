const assert=require('node:assert/strict');
const M=require('./match_transition.js');
const norm=a=>Math.hypot(...a),sub=(a,b)=>a.map((v,i)=>v-b[i]);
const near=(a,b,e=1e-7)=>assert.ok(norm(sub(a,b))<e,JSON.stringify({a,b,e}));
let peakCorrection=0,peakSlip=0;
for(const moving of [false,true])for(const rate of [5,10,18]){
  const options={moving,rate},initial=M.old(moving),start=M.sample(0,'contact',options);
  near(start.root.p,initial.root.p);near(start.root.v,initial.root.v);
  for(let i=0;i<2;i++){
    near(start.feet[i].target,initial.feet[i].p);
    near(start.feet[i].velocity,initial.feet[i].v);
  }
  for(let j=0;j<=600;j++){
    const t=j/600,s=M.sample(t,'contact',options);
    peakCorrection=Math.max(peakCorrection,norm(s.pelvisCorrection));
    if(t<=.28){
      peakSlip=Math.max(peakSlip,norm(sub(s.feet[0].leg.foot,s.feet[0].anchor)));
      near(s.feet[0].leg.foot,s.feet[0].anchor);
    }
    for(const f of s.feet){
      assert.ok(Math.abs(norm(sub(f.leg.knee,f.leg.hip))-.48)<1e-8);
      assert.ok(Math.abs(norm(sub(f.leg.foot,f.leg.knee))-.48)<1e-8);
    }
    if(j>0&&j<600){
      const h=1e-7,lo=M.sample(t-h,'contact',options),hi=M.sample(t+h,'contact',options);
      const derivative=(a,b)=>sub(b,a).map(x=>x/(2*h));
      near(derivative(lo.root.p,hi.root.p),s.root.v,2e-5);
      for(let i=0;i<2;i++)near(derivative(lo.feet[i].target,hi.feet[i].target),s.feet[i].velocity,2e-5);
    }
  }
}
assert.ok(peakCorrection>.1);
const hard=M.sample(.28,'hard'),locked=M.sample(.28,'contact');
assert.ok(norm(sub(hard.feet[0].leg.foot,locked.feet[0].anchor))>.1);
assert.throws(()=>M.sample(-1));
console.log('Transition checks passed. Peak anchor error '+peakSlip+'; peak pelvis correction '+peakCorrection);
