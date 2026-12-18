const assert=require('node:assert/strict');
const P=require('./cast_prediction.js');
function authority(inputs,deny){
  let state=P.initial(),events=[];
  for(const input of inputs){
    const out=P.step(state,input,!(deny&&input&&input.kind==='cast'&&input.seq===1));
    state=out.state;events.push(...out.events);
  }
  return {state,events};
}
for(const cancel of [false,true])for(const deny of [false,true]){
  const inputs=P.scenario(cancel),expected=authority(inputs,deny);
  for(let lag=0;lag<=20;lag++){
    const run=P.simulate(inputs,lag,deny);
    assert.deepEqual(run.server,expected.state);
    assert.deepEqual(run.client,expected.state);
    assert.equal(new Set(run.cues.map(c=>c.id)).size,run.cues.length);
    const confirmed=run.cues.filter(c=>c.status==='confirmed').map(c=>c.id).sort();
    assert.deepEqual(confirmed,expected.events.map(e=>e.id).sort());
    assert.ok(run.cues.every(c=>c.status!=='pending'));
    if(lag>=4&&deny)assert.ok(run.cues.some(c=>c.id==='1:start'&&c.status==='rejected'));
  }
}
let s=P.initial();
let out=P.step(s,{kind:'cast',seq:1});s=out.state;
assert.equal(P.phase(s),'windup');assert.equal(out.events[0].id,'1:start');
for(let i=0;i<P.RELEASE-1;i++)s=P.step(s,null).state;
out=P.step(s,{kind:'cancel',seq:1});
assert.equal(out.events[0].name,'cancel');assert.equal(P.phase(out.state),'idle');
out=P.step(out.state,{kind:'cast',seq:1});assert.equal(out.events.length,0);
out=P.step(out.state,{kind:'cast',seq:2});assert.equal(out.events.length,0);
const a=P.simulate(P.scenario(),4,true),b=P.simulate(P.scenario(),4,true);
assert.deepEqual(a,b);
console.log('Prediction, cancellation, reconciliation and cue checks passed.');
