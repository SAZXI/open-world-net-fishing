const assert=require('node:assert/strict');
const S=require('./schooling.js');
assert.deepEqual(S.initial(72,42),S.initial(72,42));
assert.notDeepEqual(S.initial(72,42),S.initial(72,43));
let grid=S.initial(100,42),brute=S.initial(100,42),saved=0;
for(let t=0;t<180;t++){
  const options={separation:t%3!==0,alignment:t%4!==0,cohesion:t%5!==0,
    obstacle:true,obstacleX:(t*3)%S.W,obstacleY:220};
  const a=S.step(grid,options,S.DT,'grid'),b=S.step(brute,options,S.DT,'brute');
  assert.equal(a.neighbors,b.neighbors);
  saved+=b.checks-a.checks;
  for(let i=0;i<a.fish.length;i++){
    for(const k of ['x','y','vx','vy'])assert.ok(Math.abs(a.fish[i][k]-b.fish[i][k])<1e-8,k);
    const f=a.fish[i],speed=Math.hypot(f.vx,f.vy);
    assert.ok(f.x>=0&&f.x<S.W&&f.y>=0&&f.y<S.H);
    assert.ok(speed>=28-1e-8&&speed<=85+1e-8);
  }
  grid=a.fish;brute=b.fish;
}
assert.ok(saved>0);
const pair=[{id:0,x:2,y:100,vx:40,vy:0,phase:0},
  {id:1,x:S.W-2,y:100,vx:40,vy:0,phase:0}];
const wrapped=S.step(pair,{obstacle:false},S.DT,'grid');
assert.equal(wrapped.neighbors,2);
assert.equal(S.polarization(pair),1);
assert.throws(()=>S.step(pair,{},1));
console.log('Schooling grid and all-pairs agree over 180 ticks; candidate checks saved:',saved);
