const assert=require('node:assert/strict');
const F=require('./face_blend.js');
const base=F.evaluate(),jaw=F.evaluate({jaw:1}),smile=F.evaluate({smileL:1});
const linear=F.evaluate({jaw:1,smileL:1},false),corrected=F.evaluate({jaw:1,smileL:1},true);
for(const k of Object.keys(base))for(let axis=0;axis<2;axis++)
  assert.equal(linear[k][axis],jaw[k][axis]+smile[k][axis]-base[k][axis]);
assert.deepEqual(corrected.mouthL,[linear.mouthL[0]+3,linear.mouthL[1]+4]);
assert.deepEqual(F.evaluate({jaw:1},true),jaw);
assert.deepEqual(F.evaluate({smileL:1},true),smile);
const left=F.evaluate({smileL:1}),right=F.evaluate({smileR:1});
assert.equal(left.mouthL[0]+right.mouthR[0],320);
assert.equal(left.mouthL[1],right.mouthR[1]);
const blink=F.evaluate({blinkL:1});
assert.ok(blink.lEyeTop[1]<=blink.lEyeBottom[1]);
assert.deepEqual(blink.rEyeTop,base.rEyeTop);
for(let n=0;n<2187;n++){
  let x=n;const w={};
  for(const name of F.names){w[name]=(x%3)/2;x=Math.floor(x/3);}
  const p=F.evaluate(w);
  assert.ok(Object.values(p).flat().every(Number.isFinite));
  assert.ok(p.upper[1]<p.lower[1]);
  const paths=F.paths(p);
  assert.ok([paths.face,paths.mouth,...paths.eyes,...paths.brows].every(s=>!s.includes('NaN')));
}
assert.throws(()=>F.evaluate({jaw:1.1}));
console.log('Facial blending, symmetry and corrective checks passed.');
