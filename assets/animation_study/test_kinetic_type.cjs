const assert=require('node:assert/strict');
const K=require('./kinetic_type.js');
assert.deepEqual(K.split('Cast  the\nnet'),['Cast','  ','the','\n','net']);
if(typeof Intl.Segmenter==='function')assert.deepEqual(K.split('A👨‍👩‍👧‍👦é','grapheme'),['A','👨‍👩‍👧‍👦','é']);
const p=K.plan(5,3,.1);
assert.ok(Math.abs(p.full-.68)<1e-9);
assert.ok(Math.abs(p.hold-2.1)<1e-9);
assert.equal(K.sample(p,0,0).opacity,0);
assert.equal(K.sample(p,4,1).opacity,1);
assert.equal(K.sample(p,0,3).opacity,0);
const crowded=K.plan(100,1,.25);
assert.ok(crowded.gap<.25&&crowded.hold<1e-9);
for(let i=0;i<crowded.count;i++)for(let t=0;t<=100;t++){
  const s=K.sample(crowded,i,t/100);
  assert.ok(s.opacity>=0&&s.opacity<=1&&Number.isFinite(s.offset));
}
const reduced=K.plan(3,3,.2,.28,.22,true);
assert.equal(reduced.hold,3);
assert.deepEqual(K.sample(reduced,2,0),{opacity:1,offset:0});
assert.equal(K.readingEstimate(10,200),3);
assert.throws(()=>K.plan(3,.2,.1));
assert.throws(()=>K.sample(p,5,1));
console.log('Kinetic typography timing and text checks passed.');
