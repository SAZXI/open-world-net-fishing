const assert=require('node:assert/strict'),M=require('./double_support.js');
const IK=require('./blend_contact.js');
const {add,sub,scale,dot,norm}=M;
const near=(a,b,e=1e-7)=>assert.ok(norm(sub(a,b))<e,JSON.stringify({a,b}));
near(M.project([0,0,0],[[0,0,0],[0,0,0]],[1,2]).position,[0,0,0]);
near(M.project([3,0,0],[[0,0,0],[0,0,0]],[1,2]).position,[1,0,0]);
near(M.project([1,1,0],[[0,0,0],[2,0,0]],[1,1]).position,[1,0,0]);
const bad=M.project([0,1,0],[[0,0,0],[3,0,0]],[1,1]);
assert.equal(bad.position,null);assert.equal(bad.minimumStretch,.5);
const relaxed=M.project([0,1,0],[[0,0,0],[3,0,0]],[1,1],true);
assert.equal(relaxed.feasible,false);near(relaxed.position,[1.5,0,0]);
let seed=4721;
function rand(){seed=(1664525*seed+1013904223)>>>0;return seed/4294967296;}
const vec=()=>Array.from({length:3},()=>4*rand()-2);
let both=0;
for(let j=0;j<1200;j++){
  const centers=[vec(),vec()],radii=[.5+rand()*2,.5+rand()*2],p=vec();
  const r=M.project(p,centers,radii);
  if(!r.feasible){assert.ok(norm(sub(centers[0],centers[1]))>radii[0]+radii[1]-1e-8);continue;}
  const q=r.position;if(r.active==='both spheres')both++;
  for(let i=0;i<2;i++)assert.ok(norm(sub(q,centers[i]))<=radii[i]+1e-7);
  near(q,M.project(p,centers.slice().reverse(),radii.slice().reverse()).position);
  // The projection condition holds for every feasible comparison point.
  for(let k=0;k<20;k++){
    const v=vec();
    if(centers.every((c,i)=>norm(sub(v,c))<=radii[i]))
      assert.ok(dot(sub(p,q),sub(v,q))<=1e-7);
  }
}
assert.ok(both>20);
const e=M.example(.19,1.5),seq=M.sequential(e.desired,e.centers,e.radii);
assert.ok(e.centers.some((c,i)=>norm(sub(seq,c))>e.radii[i]+1e-5));
for(let i=0;i<=500;i++){
  const e=M.example(i/500,1.5),r=M.project(e.desired,e.centers,e.radii);
  assert.ok(r.feasible);
  for(let j=0;j<2;j++){
    const hip=add(r.position,e.offsets[j]),length=e.radii[j]/2;
    // The reach margin leaves room for the IK solver's endpoint tolerance.
    const leg=IK.solveLeg(hip,e.feet[j],add(hip,[.3,-.3,0]),length,length);
    assert.ok(leg.error<2e-7);
  }
}
console.log('Two-contact projection checks passed across 1200 problems.');
