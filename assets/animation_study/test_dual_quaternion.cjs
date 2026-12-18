const assert=require('node:assert/strict'),path=require('node:path');
const D=require('./dual_quaternion_skin.js'),Q=require('./rotation_inertia.js');
const ref=require(path.resolve(__dirname,'../blender/animation_study/dual_quaternion_reference.json'));
const ts=ref.transforms.map(t=>D.rigid(t.rotation,t.translation));
let dualError=0,linearError=0;
for(let i=0;i<ref.points.length;i++){
  const p=ref.points[i],w=[1-ref.b_weights[i],ref.b_weights[i]];
  const d=D.transform(D.blend(ts,w),p),l=D.linear(ts,w,p);
  dualError=Math.max(dualError,Math.hypot(...Q.sub(d,ref.outputs.dual[i])));
  linearError=Math.max(linearError,Math.hypot(...Q.sub(l,ref.outputs.linear[i])));
  const flipped=[ts[0],{real:Q.scale(ts[1].real,-1),dual:Q.scale(ts[1].dual,-1)}];
  assert.ok(Math.hypot(...Q.sub(d,D.transform(D.blend(flipped,w),p)))<1e-9);
}
assert.ok(dualError<1e-5,'dual error '+dualError);
assert.ok(linearError<1e-5,'linear error '+linearError);
const identity=[0,0,0,1],a=D.rigid(identity,[1,2,3]),b=D.rigid(identity,[-1,0,1]);
assert.ok(Math.hypot(...Q.sub(D.transform(D.blend([a,b],[.5,.5]),[0,0,0]),[0,1,2]))<1e-9);
assert.throws(()=>D.blend([a],[0]));
assert.throws(()=>D.blend([a],[-1]));
console.log('Blender reference errors', {dualError,linearError});
