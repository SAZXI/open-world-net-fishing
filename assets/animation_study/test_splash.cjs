const assert=require('node:assert/strict');
const S=require('./splash');
const near=(a,b,tol=1e-8)=>assert.ok(Math.abs(a-b)<tol,`${a} != ${b}`);
const p={velocity:[2,4,-1],drag:0};
assert.deepEqual(S.position(p,.5),[1,4*.5-9.81*.25/2,-.5]);
const drag={velocity:[2,4,-1],drag:.8};
let pos=[0,0,0],vel=drag.velocity.slice(),dt=1e-5;
for(let i=0;i<50000;i++){
  pos=pos.map((x,k)=>x+vel[k]*dt);
  vel=vel.map((v,k)=>v+(-drag.drag*v+(k===1?-9.81:0))*dt);
}
S.position(drag,.5).forEach((x,k)=>near(x,pos[k],5e-5));
let hits=0, samples=0;
for(const strength of [.5,1,1.5,2]){
  assert.equal(S.crown(0,strength).length,0);
  assert.equal(S.crown(.55,strength).length,0);
  const crown=S.crown(.25,strength);
  assert.equal(crown.length,48);
  for(let i=0;i<crown.length;i++){
    assert.deepEqual(crown[i].points[1],crown[(i+1)%48].points[0]);
    assert.deepEqual(crown[i].points[2],crown[(i+1)%48].points[3]);
    assert.ok(crown[i].points.flat().every(Number.isFinite));
  }
  const particles=S.build(42,strength);
  assert.deepEqual(particles,S.build(42,strength));
  assert.notDeepEqual(particles,S.build(43,strength));
  assert.equal(S.sample(particles,0).drops.length,Math.round(70*strength));
  for(const particle of particles)if(particle.hit!==null){
    hits++;near(S.position(particle,particle.hit)[1],0);
    assert.ok(particle.hit>0&&particle.hit<=particle.life);
  }
  for(let i=0;i<=280;i++){
    const s=S.sample(particles,i/100);
    for(const d of s.drops)assert.ok(d.position[1]>=-1e-8&&d.alpha>=0&&d.alpha<=1);
    for(const r of s.ripples)assert.ok(r.alpha>=0&&r.alpha<=1&&r.radius>0);
    samples++;
  }
  assert.deepEqual(S.sample(particles,2.8),{drops:[],ripples:[]});
  const atHalf=S.sample(particles,.5);
  for(let frame=0;frame<=72;frame++)S.sample(particles,frame/144);
  assert.deepEqual(S.sample(particles,.5),atHalf);
}
assert.ok(hits>0);
console.log(`${samples} splash times and ${hits} water hits verified. Drag, seeding, lifetime and frame independence passed.`);
