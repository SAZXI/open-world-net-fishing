const assert=require('node:assert/strict'),R=require('./cutout_rig');
const p=R.point(R.multiply(R.translate(4,5),R.rotate(Math.PI/2)),2,0);
assert.ok(Math.hypot(p[0]-4,p[1]-7)<1e-9);
let gap=0;for(let i=0;i<1000;i++){
  const good=R.pose(i/1000),bad=R.pose(i/1000,true);
  assert.ok(good.gap<1e-9);gap=Math.max(gap,bad.gap);
  assert.ok(Math.hypot(...R.point(good.lower,51,0).map((v,k)=>v-R.point(good.hand)[k]))<1e-9);
}
assert.ok(gap>6);assert.equal(R.pose(.5).handDrawing,'open');assert.equal(R.pose(0).handDrawing,'fist');
console.log('Cutout rig tests passed.',{maxWrongPivotGap:gap});
