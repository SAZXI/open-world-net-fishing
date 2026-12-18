const assert=require('node:assert/strict'),B=require('./blend_space.js');
const near=(a,b,t=1e-8)=>assert.ok(Math.abs(a-b)<t,a+' != '+b);
const dist=(a,b)=>Math.hypot(...a.map((x,i)=>x-b[i]));
for(let x=-2;x<=2;x+=.1)for(let z=-2;z<=3;z+=.1){
  const r=B.weights([x,z]),w=r.weights;
  near(w.reduce((a,b)=>a+b,0),1);assert.ok(w.every(v=>v>=0&&v<=1));
  for(let k=0;k<2;k++)near(w.reduce((s,v,i)=>s+v*B.clips[i].v[k],0),r.velocity[k]);
  for(const sync of [true,false]){
    const p=B.sample([x,z],.37,sync);
    for(const l of p.legs){
      near(dist(l.hip,l.knee),.48);near(dist(l.knee,l.foot),.48);
      assert.ok(l.contact>=-1e-9&&l.contact<=1+1e-9);
      assert.ok(l.foot.every(Number.isFinite));
    }
  }
}
for(let i=0;i<B.clips.length;i++){
  const w=B.weights(B.clips[i].v).weights;
  near(w[i],1);
}
// A pure forward walk has a planted foot during early stance.
for(const speed of B.footSpeed([0,1],.1,true).slice(0,1))near(speed,0,1e-6);
function disagreement(v,sync){
  let sum=0;for(let i=0;i<600;i++){
    const p=B.sample(v,i/120,sync);
    for(const l of p.legs)sum+=l.contact*(1-l.contact);
  }return sum/1200;
}
assert.ok(disagreement([.4,.6],true)<disagreement([.4,.6],false));
function stanceSpeed(matchStride){
  let sum=0,n=0;
  for(let i=0;i<600;i++){
    const t=i/120,p=B.sample([.4,1],t,true,{matchStride}),s=B.footSpeed([.4,1],t,true,{matchStride});
    p.legs.forEach((l,k)=>{if(l.contact>.999){sum+=s[k];n++}});
  }
  return sum/n;
}
assert.ok(stanceSpeed(true)<stanceSpeed(false));
const shifted=B.sample([0,1.5],.4,true,{phaseOffset:.25});
near(shifted.phase,((.4*shifted.frequency+.25)%1+1)%1);
assert.throws(()=>B.weights([NaN,0]));
console.log('Blend-space checks passed. Mean stance disagreement '+disagreement([.4,.6],true).toFixed(3)+' aligned, '+disagreement([.4,.6],false).toFixed(3)+' independent.');
