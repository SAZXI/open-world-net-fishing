const assert=require('node:assert/strict');
const M=require('./motion_matching.js');
const rows=M.database(),scale=M.scales(rows);
assert.equal(rows.length,360);
for(const r of rows){
  for(const k of ['trajectory','position','velocity']){
    assert.ok(r.feature[k].every(Number.isFinite));
    assert.ok(scale[k].every(x=>x>=0.05));
  }
  const hit=M.search(rows,r.feature,scale);
  assert.ok(hit.total<1e-12,'A stored pose must match itself');
}
const straight=M.trajectory({speed:2,side:1,turn:0},0.5);
assert.deepEqual(straight,[1,0.5,0]);
const curve=M.trajectory({speed:1,side:0,turn:1},Math.PI/2);
assert.ok(Math.abs(curve[0]-1)<1e-12&&Math.abs(curve[1]-1)<1e-12);
const c=M.clips[1],phase=0.21,h=1e-6;
const a=M.feet(c,phase-h*c.frequency),b=M.feet(c,phase+h*c.frequency),f=M.feet(c,phase);
for(let foot=0;foot<2;foot++)for(let axis=0;axis<3;axis++){
  const derivative=(b[foot].position[axis]-a[foot].position[axis])/(2*h);
  assert.ok(Math.abs(derivative-f[foot].velocity[axis])<1e-7);
}
const current=rows[59],next=rows[0];
const noWeights={trajectory:0,position:0,velocity:0,contact:0};
const wrap=M.search(rows,next.feature,scale,{current,allowed:[0],weights:noWeights,continuationWeight:1});
assert.equal(wrap.row.frame,0);
assert.equal(wrap.total,0);
assert.equal(M.search(rows,next.feature,scale,{allowed:[]}),null);
const run=rows.find(r=>r.clip===2);
const locked=M.search(rows,run.feature,scale,{current:rows[0],weights:noWeights,switchPenalty:10});
assert.equal(locked.row.clip,0);
const contactA={...next.feature,contact:[true,true]},contactB={...next.feature,contact:[false,false]};
assert.equal(M.costs(contactA,contactB,scale,{...noWeights,contact:3}).contact,6);
const query=M.feature({speed:2,side:0.3,turn:0.4,frequency:2},0.25);
const best=M.search(rows,query,scale);
for(const row of rows){
  const total=Object.values(M.costs(query,row.feature,scale,{})).reduce((a,b)=>a+b,0);
  assert.ok(best.total<=total+1e-12);
}
console.log('Motion matching checks passed across 360 frames.');
