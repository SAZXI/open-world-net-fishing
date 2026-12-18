const assert=require('node:assert/strict'), L=require('./animation_lod');
assert.equal(L.tier(11),0);assert.equal(L.tier(12),1);assert.equal(L.tier(80),3);
assert.equal(L.tier(12.5,0),0);assert.equal(L.tier(13.3,0),1);
assert.equal(L.tier(11,1),1);assert.equal(L.tier(10.7,1),0);
for(let t=0;t<120;t++)assert.ok(Math.abs(L.sample(t,60)-L.angle(t/60))<1e-12);
for(const rate of L.rates)for(const interp of [true,false]){
  const player=L.player();
  for(let t=0;t<120;t++)assert.ok(Math.abs(player.sample(t,rate,1,interp)-L.sample(t,rate,1,interp))<1e-12);
  assert.ok(player.evaluations<=Math.ceil(120*rate/60)+2);
}
const full=L.study({lod:false,cull:false}), reduced=L.study(), held=L.study({interpolate:false});
assert.equal(full.evaluations,300*240);assert.ok(full.max<1e-9);
assert.ok(reduced.evaluations<full.evaluations);assert.ok(reduced.mean<held.mean);
assert.ok(reduced.visible<300);assert.throws(()=>L.sample(0,7));
console.log('Animation LOD tests passed.',{full,reduced,held});
