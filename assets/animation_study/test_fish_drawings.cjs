const assert=require('node:assert/strict'),F=require('./fish_drawings');
function area(p){return Math.abs(p.reduce((s,a,i)=>{const b=p[(i+1)%p.length];return s+a[0]*b[1]-a[1]*b[0]},0)/2)}
let min=Infinity,max=0;
for(let f=0;f<16;f++)for(const mode of ['twos','ones','extremes']){
  const p=F.pose(f,mode),outline=F.outline(p),parts=F.parts(p);
  assert.ok(outline.flat().every(Number.isFinite));
  assert.ok(!/NaN|Infinity/.test(parts.body+parts.tail));
  const a=area(outline);min=Math.min(min,a);max=Math.max(max,a);
  assert.deepEqual(F.pose(f+16,mode),p);
  if(f%2===0&&mode==='twos')assert.deepEqual(p,F.drawing(f/2));
  if(f%2===1&&mode==='twos')assert.deepEqual(p,F.drawing((f-1)/2));
}
assert.ok(max/min<1.25,`Silhouette area ratio ${max/min}`);
assert.notDeepEqual(F.pose(3,'ones'),F.pose(3,'twos'));
assert.notDeepEqual(F.pose(4,'ones'),F.pose(4,'extremes'));
console.log(`2D fish: 48 pose and exposure checks passed. Silhouette area ratio ${(max/min).toFixed(3)}.`);
