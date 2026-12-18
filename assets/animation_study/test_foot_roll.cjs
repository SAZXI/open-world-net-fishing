const assert=require('node:assert/strict'),F=require('./foot_roll');
const dist=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
let minHeight=Infinity;
for(let i=0;i<=2000;i++){
  const t=i/2000,p=F.sample(t),h=F.point(p,F.heel),toe=F.point(p,F.toe);
  minHeight=Math.min(minHeight,h[1],toe[1]);
  if(p.contact==='heel')assert.ok(dist(h,[-.12,0])<1e-9);
  if(p.contact==='toe')assert.ok(dist(toe,[.22,0])<1e-9);
  if(p.contact==='flat')assert.ok(Math.abs(h[1])+Math.abs(toe[1])<1e-9);
}
assert.ok(minHeight>-1e-9);
for(const t of [.15,.55,.68]){
  const a=F.sample(t-1e-7),b=F.sample(t+1e-7);
  assert.ok(dist(a.ankle,b.ankle)<1e-5&&Math.abs(a.angle-b.angle)<1e-5);
}
const end=F.sample(1),next=F.sample(0);
assert.ok(dist(end.ankle,[next.ankle[0]+1.2,next.ankle[1]])<1e-9);
console.log('Foot roll tests passed.',{minHeight});
