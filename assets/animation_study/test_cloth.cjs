const assert=require('node:assert/strict');
const C=require('./cloth_sim');
const a=C.bake({},3,30),b=C.bake({},3,30),off=C.bake({collision:false},1,30);
assert.deepEqual(a.frames,b.frames);
assert.equal(a.frames.length,91);
assert.ok(a.stats.every(s=>s.pinError<1e-10 && s.penetration<1e-8 && s.surfacePenetration<1e-4 && Number.isFinite(s.stretch)));
assert.ok(a.stats.some(s=>s.contacts>0));
assert.ok(off.stats.some(s=>s.surfacePenetration>.01));
for(const frame of a.frames)for(const p of frame)assert.ok(p.every(Number.isFinite));
for(let f=1;f<a.frames.length;f++){
  const mid=a.frames[f].map((p,i)=>p.map((v,j)=>(v+a.frames[f-1][i][j])/2));
  for(let y=0;y<a.ny-1;y++)for(let x=0;x<a.nx-1;x++){
    const i=y*a.nx+x;
    for(const tri of [[i,i+1,i+a.nx+1],[i,i+a.nx+1,i+a.nx],[i,i+1,i+a.nx],[i+1,i+a.nx+1,i+a.nx]]){
      assert.ok(C.triangleDistance(a.sphere.center,...tri.map(j=>mid[j]))>=a.sphere.radius-1e-4);
    }
  }
}
assert.throws(()=>C.bake({dt:1/100},1,30));
console.log('Cloth determinism, pins, vertex collisions and time-step checks passed');
