const assert=require('node:assert/strict');
const R=require('./time_remap.js');
const knots=v=>v.map((x,i)=>({u:i/(v.length-1),v:x}));
const near=(a,b,eps=1e-8)=>assert.ok(Math.abs(a-b)<eps,a+' vs '+b);
const constant=R.make(knots([1,1,1,1,1]),6,4);
near(R.sourceAt(constant,3),2);near(R.speedAt(constant,3),2/3);
near(R.outputAt(constant,1.75),2.625);
const hold=R.make(knots([2,0,0,1,2]),4,4);
near(R.sourceAt(hold,1),R.sourceAt(hold,2));
near(R.outputAt(hold,R.sourceAt(hold,1)),1);
near(R.speedAt(hold,1.5),0);
let seed=17;
function random(){seed=(seed*16807)%2147483647;return (seed-1)/2147483646;}
for(let n=0;n<200;n++){
  const k=knots(Array.from({length:5},()=>.01+random()*3)),duration=2+random()*6;
  const m=R.make(k,duration,4);
  near(R.sourceAt(m,0),0);near(R.sourceAt(m,duration),4);
  let last=0;
  for(let i=1;i<=100;i++){
    const t=duration*i/100,s=R.sourceAt(m,t);
    assert.ok(s>=last-1e-10);last=s;
    near(R.outputAt(m,s),t);
    assert.ok(R.speedAt(m,t)>=0);
  }
}
assert.equal(R.firstFrameAt(1.75,24),43);
assert.equal(R.firstFrameAt(1.751,24),44);
assert.throws(()=>R.make(knots([0,0]),4,4));
assert.throws(()=>R.make(knots([1,-1]),4,4));
assert.throws(()=>R.make([{u:0,v:1},{u:.5,v:1}],4,4));
console.log('Time remapping, inverse, hold and event-frame checks passed.');
