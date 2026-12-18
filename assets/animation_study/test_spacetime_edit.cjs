const assert=require('node:assert/strict');
const M=require('./spacetime_edit.js');
const near=(a,b,e=1e-8)=>assert.ok(Math.abs(a-b)<e,a+' versus '+b);
for(const [first,last] of [[8,13],[20,40],[43,55]]){
  for(const moving of [false,true])for(const lambda of [1e-6,1e-4,.1]){
    const s=M.study(first,last,moving,lambda);
    for(let i=first;i<=last;i++){
      near(s.smooth[i],s.targets[i]);near(s.vertical.smooth[i],0);
      near(s.local[i],s.targets[i]);near(s.vertical.local[i],0);
    }
    for(const [original,global,local,hard] of [
      [s.original,s.smooth,s.local,s.hard],
      [s.vertical.original,s.vertical.smooth,s.vertical.local,s.vertical.hard]]){
      const d=global.map((v,i)=>v-original[i]),l=local.map((v,i)=>v-original[i]),h=hard.map((v,i)=>v-original[i]);
      near(d[0],0);near(d.at(-1),0);near(l[0],0);near(l.at(-1),0);
      assert.ok(M.energy(d,lambda)<=M.energy(l,lambda)+1e-9);
      assert.ok(M.energy(d,lambda)<=M.energy(h,lambda)+1e-9);
      const gradient=d.map(v=>lambda*v);
      for(let i=1;i<d.length-1;i++){
        const a=d[i-1]-2*d[i]+d[i+1];
        gradient[i-1]+=a;gradient[i]-=2*a;gradient[i+1]+=a;
      }
      for(let i=1;i<d.length-1;i++)if(i<first||i>last)near(gradient[i],0);
    }
    const original=s.vertical.original,zero=Array(M.count).fill(0);
    const bounded=M.boundedEdit(original,zero,first,last,lambda);
    assert.ok(bounded.values.every(v=>v>=-1e-9));
    for(let i=first;i<=last;i++)near(bounded.values[i],0);
    const g=bounded.delta.map(v=>lambda*v);
    for(let i=1;i<g.length-1;i++){
      const a=bounded.delta[i-1]-2*bounded.delta[i]+bounded.delta[i+1];
      g[i-1]+=a;g[i]-=2*a;g[i+1]+=a;
    }
    for(let i=1;i<g.length-1;i++)if(i<first||i>last){
      if(bounded.active.includes(i))assert.ok(g[i]>=-1e-9);
      else near(g[i],0);
    }
    const unconstrained=M.edit(original,zero,first,last,lambda);
    assert.ok(M.energy(unconstrained.delta,lambda)<=M.energy(bounded.delta,lambda)+1e-9);
  }
}
assert.throws(()=>M.edit([0,0,0,0],[0,0,0,0],0,2));
assert.throws(()=>M.boundedEdit([-1,0,0,0],[0,0,0,0],1,2));
console.log('Spacetime contact optimization checks passed.');
