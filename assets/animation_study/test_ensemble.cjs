const assert=require('node:assert/strict'),E=require('./ensemble');
const direct=E.review(),blocked=E.review({delay:.35,lanes:true});
assert.ok(direct.min<.01&&direct.overlapSamples>0);
assert.ok(blocked.min>.45&&blocked.overlapSamples===0,JSON.stringify(blocked));
for(const actor of E.actors){
  assert.deepEqual(E.pose(actor,-1,{delay:.35,lanes:true}),[-4*actor.dir,actor.row-1]);
  const end=E.pose(actor,3,{delay:.35,lanes:true});
  assert.ok(Math.abs(end[0]-4*actor.dir)<1e-9&&Math.abs(end[1]-(actor.row-1))<1e-9);
}
assert.throws(()=>E.pose(E.actors[0],0,{duration:0}));
console.log('Ensemble checks passed.',{direct,blocked});
