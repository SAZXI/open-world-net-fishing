const assert=require('node:assert/strict'),K=require('./knee_limited_support.js'),M=require('./double_support.js');
const {add,sub,scale,norm}=M,rad=d=>d*Math.PI/180;
const range=K.range(.48,.46,rad(15),rad(120));
assert.ok(Math.abs(K.flex(range[0],.48,.46)-rad(120))<1e-10);
assert.ok(Math.abs(K.flex(range[1],.48,.46)-rad(15))<1e-10);
assert.throws(()=>K.range(.5,.5,2,1));
const c=[[0,0,0],[1,0,0]],r=[[.5,1],[.5,1]];
const q=K.project([.5,0,0],c,[[.8,1],[.8,1]]);
assert.ok(q.feasible&&Math.abs(q.distance-Math.sqrt(.39))<1e-7);
assert.equal(K.project([0,0,0],[[0,0,0],[4,0,0]],r).feasible,false);
assert.equal(K.project([0,0,0],[[0,0,0],[0,0,0]],[[.8,1],[.1,.5]]).feasible,false);
assert.ok(K.project([0,0,0],[[0,0,0],[0,0,0]],r).feasible);
let seed=971;
const rand=()=>{seed=(1664525*seed+1013904223)>>>0;return seed/4294967296;};
const vec=()=>Array.from({length:3},()=>4*rand()-2);
let feasible=0;
for(let i=0;i<1000;i++){
  const c=[vec(),vec()],r=[0,1].map(()=>{const lo=rand();return [lo,lo+.1+rand()*2];}),p=vec();
  const q=K.project(p,c,r),rev=K.project(p,c.slice().reverse(),r.slice().reverse());
  assert.equal(q.feasible,rev.feasible);
  if(!q.feasible)continue;
  feasible++;
  for(let j=0;j<2;j++){
    const d=norm(sub(q.position,c[j]));
    assert.ok(d>=r[j][0]-1e-7&&d<=r[j][1]+1e-7);
  }
  assert.ok(Math.abs(q.distance-rev.distance)<1e-7);
  for(let k=0;k<100;k++){
    const v=vec(),ds=c.map(x=>norm(sub(v,x)));
    if(ds.every((d,j)=>d>=r[j][0]&&d<=r[j][1]))
      assert.ok(q.distance<=norm(sub(p,v))+1e-7);
  }
}
assert.ok(feasible>300);
console.log('Knee-limited shell checks passed across 1000 problems.');
