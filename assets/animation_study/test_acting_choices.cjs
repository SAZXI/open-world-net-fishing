const assert=require('node:assert/strict'),A=require('./acting_choices.js');
const near=(a,b,t=1e-8)=>assert.ok(Math.abs(a-b)<t,a+' != '+b);
const dist=(a,b)=>Math.hypot(...a.map((v,i)=>v-b[i]));
for(const variant of ['eager','reluctant']){
  for(let i=0;i<=840;i++){
    const p=A.sample(variant,i/240);
    near(dist(p.hip,p.shoulder),.48);near(dist(p.shoulder,p.head),.16);
    near(dist(p.arm.start,p.arm.elbow),.38);near(dist(p.arm.elbow,p.arm.hand),.34);
    near(dist(p.offArm.start,p.offArm.elbow),.38);near(dist(p.offArm.elbow,p.offArm.hand),.34);
    assert.ok(p.arm.reachable&&p.arm.error<1e-8);
    for(const l of p.legs){near(dist(l.hip,l.knee),.46);near(dist(l.knee,l.foot),.45)}
    if(p.time>=A.release){near(dist(p.net.position,[.82,1.32]),0);near(p.net.angle,80*Math.PI/180)}
  }
  const before=A.sample(variant,2-1e-5),at=A.sample(variant,2),after=A.sample(variant,2+1e-5);
  assert.ok(dist(before.net.position,at.net.position)<1e-7);
  assert.ok(dist(after.net.position,at.net.position)<1e-8);
  assert.ok(dist(before.arm.hand,at.arm.hand)<1e-7);
}
const eager=A.sample('eager',.52),reluctant=A.sample('reluctant',.52);
assert.ok(eager.gaze>0&&reluctant.gaze<-Math.PI/2);
assert.ok(eager.hip[0]>0&&reluctant.hip[0]<0);
assert.throws(()=>A.sample('unknown',0));
console.log('Acting checks passed for both 3.5-second performances.');
