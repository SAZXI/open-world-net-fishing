const assert=require('node:assert/strict');
const S=require('./rigid_spin');
const norm=a=>Math.hypot(...a), dist=(a,b)=>norm(a.map((v,i)=>v-b[i]));
const sim=S.simulate([2,3,4]), initial=S.invariants(sim.states[0],sim.I);
let maxE=0,maxL=0;
for(const state of sim.states){
  const inv=S.invariants(state,sim.I);
  maxE=Math.max(maxE,Math.abs(inv.energy-initial.energy));
  maxL=Math.max(maxL,dist(inv.momentum,initial.momentum));
  assert.ok(Math.abs(norm(state.slice(0,4))-1)<1e-12);
}
assert.ok(maxE<1e-8&&maxL<1e-8,`${maxE}, ${maxL}`);
const axis=S.simulate([0,3,0],undefined,1,120);
const expected=S.constantSpin([0,3,0],1);
assert.ok(dist(axis.states.at(-1),expected)<1e-8);
const coarse=S.simulate([2,3,4],undefined,2,30),fine=S.simulate([2,3,4],undefined,2,60);
const ref=S.simulate([2,3,4],undefined,2,480).states.at(-1);
assert.ok(dist(fine.states.at(-1),ref)<dist(coarse.states.at(-1),ref)/8);
const naive=S.invariants(S.constantSpin([2,3,4],1),sim.I);
assert.ok(dist(naive.momentum,initial.momentum)>.1);
assert.ok(dist(S.sample(sim,.5),sim.states[120])<1e-10);
console.log(`Torque-free spin: max energy drift ${maxE.toExponential(2)}, world momentum drift ${maxL.toExponential(2)}. Axis and convergence checks passed.`);
