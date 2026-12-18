const assert=require('node:assert/strict'),S=require('./cue_sync.js');
const near=(a,b)=>assert.ok(Math.abs(a-b)<1e-10,a+' versus '+b);
near(S.frameTime(1),0);near(S.frameTime(48),47/24);
for(let f=1;f<=48;f++)assert.equal(Math.floor(S.frameSeekTime(f)*24)+1,f);
near(S.cueTime(20,100),19/24+.1);
near(S.cueTime(20,-100),19/24-.1);
near(S.audioTime(.8,100),.7);
assert.deepEqual(S.state(0,100),{active:false,time:0});
assert.deepEqual(S.state(1.95,-100),{active:false,time:2});
for(let f=1;f<=48;f++)for(const delay of [-250,-100,0,100,250]){
  const t=S.cueTime(f,delay);
  near(S.audioTime(t,delay),S.frameTime(f));
}
assert.throws(()=>S.frameTime(0));assert.throws(()=>S.audioTime(NaN,0));
console.log('Cue synchronization checks passed.');
