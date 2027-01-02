const assert=require('node:assert/strict');
const w=require('./wave_lab.js');
const fixture=require('./studio_surface_fixture.json');
for(const f of fixture) {
  const d=w.surface(f.x,f.z,f.t,f.a,f.s,f.scale);
  const values=[d.dx,d.dy,d.dz];
  assert.ok(values.every((v,i)=>Math.abs(v-f.displacement[i])<1e-6));
  assert.ok(d.normal.every((v,i)=>Math.abs(v-f.normal[i])<1e-6));
  assert.ok(Math.abs(w.height(f.x,f.z,f.t,f.a,f.scale)-f.height)<1e-8);
}
for(const a of [0,.4,3]) for(const s of [0,.2,.92]) for(let i=0;i<30;i++) {
  const x= i*13.7-120,z=-4000+i*7.1,t=1234.5+i*.17;
  const d=w.surface(x,z,t,a,s);
  const inv=w.inverse(x+d.dx,z+d.dz,t,a,s);
  assert.ok(inv.residual<1e-6);
  assert.ok(Math.abs(inv.height-d.dy)<1e-6);
  assert.ok(Math.abs(w.height(x,z,t,a)-d.dy)<1e-10);
  assert.ok(Math.abs(Math.hypot(...d.normal)-1)<1e-10);
  const e=.001, p=w.surface(x+e,z,t,a,s), m=w.surface(x-e,z,t,a,s);
  const q=w.surface(x,z+e,t,a,s), r=w.surface(x,z-e,t,a,s);
  const tx=[1+(p.dx-m.dx)/(2*e),(p.dy-m.dy)/(2*e),(p.dz-m.dz)/(2*e)];
  const tz=[(q.dx-r.dx)/(2*e),(q.dy-r.dy)/(2*e),1+(q.dz-r.dz)/(2*e)];
  const n=[tz[1]*tx[2]-tz[2]*tx[1],tz[2]*tx[0]-tz[0]*tx[2],tz[0]*tx[1]-tz[1]*tx[0]];
  const mag=Math.hypot(...n);
  assert.ok(n.every((v,j)=>Math.abs(v/mag-d.normal[j])<1e-7));
}
for(const v of w.waves) {
  const phase=t=>Math.sin(v.k*(v.x*13+v.z*27)-v.omega*(t%v.period));
  assert.ok(Math.abs(phase(3.7)-phase(3.7+v.period))<1e-10);
}
console.log('Wave lab inverse, normals, height and period checks passed.');
