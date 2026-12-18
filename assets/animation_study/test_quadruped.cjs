const assert=require('node:assert/strict'),Q=require('./quadruped.js');
const close=(a,b,t=1e-7)=>Math.abs(a-b)<t;
for(const gait of Object.keys(Q.gaits)){
  let maxError=0,flight=0;
  for(let i=0;i<=700;i++){
    const t=i/1000,p=Q.sample(t,{gait});
    if(!p.legs.some(l=>l.planted))flight++;
    for(const l of p.legs){
      assert.ok(close(Math.hypot(l.knee[0]-l.hip[0],l.knee[1]-l.hip[1]),.48));
      assert.ok(close(Math.hypot(l.end[0]-l.knee[0],l.end[1]-l.knee[1]),.48));
      maxError=Math.max(maxError,l.error);
      if(l.planted){
        assert.equal(l.foot[1],0);
        const next=Q.sample(t+1e-5,{gait}).legs.find(n=>n.id===l.id);
        if(next.planted)assert.ok(close(l.foot[0],next.foot[0]));
      }
    }
  }
  assert.ok(maxError<1e-7,gait+' unreachable at default speed');
  if(gait==='walk')assert.equal(flight,0);
  console.log(gait,'flight samples',flight,'max reach error',maxError.toExponential(2));
}
assert.equal(Q.contains(Q.hull([[0,0],[1,0],[1,1],[0,1]]),[.5,.5]),true);
assert.equal(Q.contains([[0,0],[1,0]],[.5,0]),false);
assert.throws(()=>Q.sample(0,{gait:'unknown'}));
assert.throws(()=>Q.sample(0,{period:0}));
assert.ok(Q.sample(.1,{speed:4}).legs.some(l=>l.error>.01));
