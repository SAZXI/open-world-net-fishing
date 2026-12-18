const assert=require('node:assert/strict'),C=require('./blend_contact.js');
const near=(a,b,t=1e-8)=>assert.ok(Math.abs(a-b)<t,a+' != '+b);
const dist=(a,b)=>Math.hypot(...a.map((v,i)=>v-b[i]));
for(const moving of [false,true])for(const t of [0,.3,2]){
  const d=C.deck(t,moving),p=[.2,.035,-.7];
  near(dist(C.local(C.world(p,d),d),p),0);
}
const far=C.solveLeg([0,1,0],[0,-2,0],[0,.5,.2]);
assert.equal(far.reachable,false);near(dist(far.hip,far.knee),.48);near(dist(far.knee,far.foot),.48);
assert.ok(far.error>2);
const solver=C.create({blendTime:.1}),platform=C.deck(0,false);
const pose={root:[0,0,0],legs:[0,1].map(()=>({hip:[0,.82,0],knee:[0,.4,.2],foot:[0,.035,0],contact:1}))};
let a=solver.update(pose,platform,.05);
near(a[0].weight,.5);a=solver.update(pose,platform,.05);near(a[0].weight,1);
pose.legs.forEach(l=>l.contact=.7);
a=solver.update(pose,platform,.05);assert.equal(a[0].locked,true);
pose.legs.forEach(l=>l.contact=.2);
a=solver.update(pose,platform,.05);assert.equal(a[0].locked,false);near(a[0].weight,.5);
a=solver.update(pose,platform,.05);near(a[0].weight,0);
assert.equal(a[0].anchor,null);
function measure(frames){
  let n=0,raw=0,corrected=0,unreachable=0;
  for(let i=1;i<frames.length;i++)for(let k=0;k<2;k++){
    const a=frames[i-1].legs[k],b=frames[i].legs[k];
    near(dist(b.corrected.hip,b.corrected.knee),.48);
    near(dist(b.corrected.knee,b.corrected.foot),.48);
    if(b.weight===1&&!b.corrected.reachable)unreachable++;
    if(a.weight===1&&b.weight===1&&a.corrected.reachable&&b.corrected.reachable){
      n++;raw+=C.slip(frames,i,k,'raw');corrected+=C.slip(frames,i,k,'corrected');
    }
  }
  assert.ok(n>100);return {raw:raw/n,corrected:corrected/n,unreachable};
}
const fixed=measure(C.bake([.4,1])),moving=measure(C.bake([.4,1],{moving:true}));
const wrong=measure(C.bake([.4,1],{moving:true,space:'world'}));
assert.ok(fixed.raw>.1&&fixed.corrected<1e-8);
assert.ok(moving.corrected<1e-8&&wrong.corrected>.1&&wrong.unreachable>0);
assert.throws(()=>C.create({enter:.4,exit:.8}));
assert.throws(()=>C.create().update(pose,platform,0));
console.log('Contact checks passed. Moving-deck support lock '+moving.corrected.toExponential(2)+' m/s, world lock '+wrong.corrected.toFixed(3)+' m/s.');
