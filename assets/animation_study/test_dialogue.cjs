const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const M=require('./dialogue_motion');
const take=JSON.parse(fs.readFileSync(path.join(__dirname,'dialogue_take.json'),'utf8').replace(/^\uFEFF/,''));
const shapes=require('./viseme_shapes.json');
assert.ok(take.cues.length>5 && shapes.mapping.length===22);
for(let i=0;i<take.cues.length;i++){
  const cue=take.cues[i];
  assert.ok(i===0 || cue.timeMs>take.cues[i-1].timeMs);
  assert.ok(shapes.shapes[shapes.mapping[cue.viseme]]);
}
for(let ms=0;ms<=2020;ms+=2){
  const w=M.weightsAt(take.cues,shapes.mapping,ms);
  assert.ok(Math.abs(Object.values(w).reduce((a,b)=>a+b,0)-1)<1e-8);
  const d=M.dimensions(w,shapes.shapes);
  assert.ok(d.width>0 && d.height>0);
}
assert.equal(M.blink(.57),1);
assert.equal(M.blink(.8),0);
assert.equal(M.cueAt(take.cues,0).viseme,0);
assert.equal(M.cueAt(take.cues,160).viseme,21);
console.log('Dialogue cue, blend and blink checks passed');
