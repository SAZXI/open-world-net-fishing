const assert=require('node:assert/strict'),M=require('./fish_lure_performance.js');
const fs=require('node:fs'),path=require('node:path');
for(const mode of ['uniform','revised']){
  const rows=M.exposures(mode);
  assert.equal(rows.length,M.poses.length);
  assert.equal(rows[0].start,1);assert.equal(rows.at(-1).end,48);
  rows.forEach((r,i)=>{
    assert.ok(r.duration>0);if(i)assert.equal(r.start,rows[i-1].end+1);
    for(let f=r.start;f<=r.end;f++)assert.equal(M.drawing(f,mode),i);
    assert.ok(M.svg(i).includes('viewBox="0 0 640 360"'));
  });
}
const a=M.exposures('uniform'),b=M.exposures('revised');
const beat=(rows,name)=>rows.find(r=>r.beat===name);
assert.ok(beat(b,'Anticipate').duration>beat(a,'Anticipate').duration);
assert.ok(beat(b,'Turn breakdown').duration<beat(a,'Turn breakdown').duration);
assert.throws(()=>M.drawing(0));assert.throws(()=>M.exposures('missing'));
const original=M.schedules.revised.slice();
let timing=original.slice();
for(let i=0;i<500;i++){
  const from=i%timing.length,to=(from+1)%timing.length;
  if(timing[from]>1){
    const next=M.transfer(timing,from,to);
    assert.notEqual(next,timing);
    timing=next;
  }
  const rows=M.exposures(timing);
  assert.equal(rows.at(-1).end,48);
  for(let f=1;f<=48;f++)assert.ok(rows[M.drawing(f,timing)]);
}
assert.deepEqual(M.schedules.revised,original);
assert.throws(()=>M.transfer([1],0,1));
assert.throws(()=>M.transfer(original,0,0));
assert.throws(()=>M.transfer(original,0,1,original[0]));
assert.throws(()=>M.validateTiming(original.map(()=>1)));
assert.throws(()=>M.validateTiming(original.map(x=>x+.1)));
const doc=M.timingDocument(timing,'Hold the recognition longer.');
assert.deepEqual(M.readTimingDocument(JSON.parse(JSON.stringify(doc))),doc);
assert.throws(()=>M.readTimingDocument({...doc,fps:30}));
assert.throws(()=>M.readTimingDocument({...doc,note:'x'.repeat(4001)}));
assert.throws(()=>M.readTimingDocument({...doc,timing:[]}));
const animation=M.animatedSvg(timing,'<test> & review');
assert.ok(animation.includes('&lt;test&gt; &amp; review'));
const groups=[...animation.matchAll(/data-drawing="(\d+)"[\s\S]*?keyTimes="([^"]+)" values="([^"]+)"/g)];
assert.equal(groups.length,13);
for(let frame=1;frame<=48;frame++){
  const time=(frame-.5)/48,visible=[];
  for(const [,index,keys,values] of groups){
    const times=keys.split(';').map(Number),states=values.split(';');
    assert.equal(times.length,states.length);
    let k=0;while(k+1<times.length&&times[k+1]<=time)k++;
    if(states[k]==='visible')visible.push(+index);
  }
  assert.deepEqual(visible,[M.drawing(frame,timing)]);
}
assert.equal(fs.readFileSync(path.join(__dirname,'fish_lure_pose_sheet.svg'),'utf8'),M.sheet()+'\n');
assert.equal(fs.readFileSync(path.join(__dirname,'fish_lure_revised.svg'),'utf8'),
  M.animatedSvg(M.schedules.revised,'Longer recognition and anticipation, followed by a brief turn.')+'\n');
console.log('Fish acting exposure checks passed.');
