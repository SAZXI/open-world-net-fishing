const assert=require('node:assert/strict'),C=require('./rotation_codec'),P=require('./pose_layers');
let seed=913;function rand(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
const rotations=Array.from({length:10000},()=>P.axis([rand()-.5,rand()-.5,rand()-.5],(rand()*2-1)*Math.PI));
rotations.push(P.identity,P.axis([1,0,0],Math.PI),P.axis([0,1,0],Math.PI-1e-8));
for(const bits of [8,12,16]){
  const bytes=C.encode(rotations,bits),decoded=C.decode(bytes,rotations.length,bits);
  assert.equal(bytes.length,Math.ceil(rotations.length*(2+3*bits)/8));
  assert.deepEqual(bytes,C.encode(rotations.map(q=>q.map(v=>-v)),bits));
  const errors=rotations.map((q,i)=>C.error(q,decoded[i]));
  assert.ok(Math.max(...errors)<[.025,.002,.00015][[8,12,16].indexOf(bits)]);
  console.log(`${bits} bits/component`,{bytes:bytes.length,maxRadians:Math.max(...errors)});
}
assert.throws(()=>C.decode(new Uint8Array(1),1,12));
assert.throws(()=>C.encode([P.identity],3));
assert.throws(()=>C.encode([[0,0,0,0]],12));
console.log('Rotation codec tests passed.');
