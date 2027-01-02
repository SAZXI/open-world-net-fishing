// Offline algebra check. This is a JS mirror, not execution of Luau or Roblox.
const assert = require("node:assert/strict");
let seed = 76431;
function random() {
  seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
  return seed / 4294967296;
}
const clamp = x => Math.max(0, Math.min(1, x));
function shore(x,z) {
  const d = Math.hypot(Math.max(Math.abs(x)-56,0), Math.max(100-z,z-140,0));
  const u = clamp(d/160);
  return .16 + .84*u*u*(3-2*u);
}
const waves = [
  [120,.72,1,.28,.3],[72,.42,.7,.8,1.7],[38,.24,-.3,1,2.6],
  [20,.12,.9,-.4,4.1],[32,.4,1,.2,.8],[24,.3,1,.46,2.1],[13,.15,1,.34,1.4]
];
const envelopes = [[240,1,.36,.6],[155,-.32,1,2.4]];
const anchors = [[32,2],[64,4],[112,8],[192,16],[352,32],[608,64],[1024,128]];
function spacing(r) {
  if(r<=32) return 2;
  for(let i=1;i<anchors.length;i++) {
    const [a,b]=[anchors[i-1],anchors[i]];
    if(r<=b[0]) return a[1]+(b[1]-a[1])*(r-a[0])/(b[0]-a[0]);
  }
  return 128;
}
// Deterministic smooth warp substitute for Roblox math.noise.
function warp(x,z,s) { return .7*Math.sin(x*.025+z*.019+s)+.25*Math.cos(x*.05-z*.04+s+8); }
function prepare(x,z) {
  const r=Math.max(Math.abs(x),Math.abs(z)), step=spacing(r);
  let edge=1-clamp((r-864)/160); edge=edge*edge*(3-2*edge);
  const terms=waves.map(([len,amp,vx,vz,offset],i)=>{
    const k=2*Math.PI/len, mag=Math.hypot(vx,vz), dx0=k*vx/mag, dz0=k*vz/mag;
    const weight=(1-clamp((step*3/len-.35)/.4))*edge;
    if(weight===0) return {s:0,c:1,height:0,dx:0,dz:0};
    let phase=k*(vx/mag*x+vz/mag*z)+offset, dx=dx0,dz=dz0;
    if(i>=4) {
      const s=offset*3;
      phase+=warp(x,z,s);
      dx+=(warp(x+.25,z,s)-warp(x-.25,z,s))*2;
      dz+=(warp(x,z+.25,s)-warp(x,z-.25,s))*2;
    }
    return {s:Math.sin(phase),c:Math.cos(phase),height:i===6?0:amp*weight,dx:amp*dx*weight,dz:amp*dz*weight};
  });
  const env=envelopes.map(([len,vx,vz,offset])=>{
    const k=2*Math.PI/len, mag=Math.hypot(vx,vz);
    const phase=k*(vx/mag*x+vz/mag*z)+offset;
    return [Math.sin(phase),Math.cos(phase),k*vx/mag,k*vz/mag];
  });
  return {terms,env,shore:shore(x,z),sx:shore(x+.5,z)-shore(x-.5,z),sz:shore(x,z+.5)-shore(x,z-.5)};
}
function clock(t) {
  return [...waves.map(([len])=>-Math.sqrt(32*2*Math.PI/len)*t),
    ...envelopes.map(([len])=>-.35*Math.sqrt(32*2*Math.PI/len)*t)]
    .map(p=>[Math.sin(p),Math.cos(p)]);
}
function pack(p,gain) {
  const terms=[];
  p.terms.forEach((t,i)=>{
    if(t.height!==0||t.dx!==0||t.dz!==0) {
      const g=i===6?gain:1;
      terms.push({...t,index:i,dx:t.dx*g,dz:t.dz*g});
    }
  });
  return terms.length?{...p,terms}:null;
}
function finish(p,clock,h,dx,dz) {
  let a=1.1, ax=0,az=0;
  p.env.forEach((t,i)=>{
    const c=clock[7+i], sn=t[0]*c[1]+t[1]*c[0], cs=t[1]*c[1]-t[0]*c[0], s=i===0?.34:.23;
    a+=s*sn; ax+=s*cs*t[2]; az+=s*cs*t[3];
  });
  const scale=p.shore*a, sx=p.shore*ax+a*p.sx, sz=p.shore*az+a*p.sz;
  const nx=-(dx*scale+h*sx), nz=-(dz*scale+h*sz), mag=Math.hypot(nx,1,nz);
  return [h*scale,nx/mag,1/mag,nz/mag];
}
function reference(p,c) {
  let h=0,dx=0,dz=0;
  p.terms.forEach((t,i)=>{
    if(t.height===0&&t.dx===0&&t.dz===0) return;
    const sn=t.s*c[i][1]+t.c*c[i][0], cs=t.c*c[i][1]-t.s*c[i][0];
    h+=t.height*sn; dx+=t.dx*cs; dz+=t.dz*cs;
  });
  return finish(p,c,h,dx,dz);
}
function optimized(p,c) {
  if(!p) return [0,0,1,0];
  let h=0,dx=0,dz=0;
  for(const t of p.terms) {
    const q=c[t.index], sn=t.s*q[1]+t.c*q[0], cs=t.c*q[1]-t.s*q[0];
    h+=t.height*sn; dx+=t.dx*cs; dz+=t.dz*cs;
  }
  return finish(p,c,h,dx,dz);
}
let maxError=0, checks=0, flat=0, artChanges=0;
for(let i=0;i<15000;i++) {
  const radius=i<3000?32:1100;
  const x=(random()*2-1)*radius, z=(random()*2-1)*radius, p=prepare(x,z);
  const q=pack(p,1), art=pack(p,1.2);
  if(!q) flat++;
  for(const t of [0,12,12.1,73.4,random()*1000]) {
    const c=clock(t), a=reference(p,c), b=optimized(q,c), d=optimized(art,c);
    for(let j=0;j<4;j++) maxError=Math.max(maxError,Math.abs(a[j]-b[j]));
    assert.equal(b[0],d[0],"Art must not change height");
    if(Math.abs(b[1]-d[1])+Math.abs(b[3]-d[3])>1e-9) artChanges++;
    checks++;
  }
}
assert(maxError<1e-12);
assert(flat>0 && artChanges>0);
let last=shore(56,120);
for(let i=1;i<=2000;i++) {
  const s=shore(56+i/10,120);
  assert(s>=last-1e-14); last=s;
}
assert(Math.abs(last-1)<1e-14);
for(const x of [56,216]) {
  assert(Math.abs(shore(x+1e-4,120)-shore(x-1e-4,120))<1e-9);
}
console.log(JSON.stringify({checks,flatPoints:flat,maxError,artChanges,shore:"monotonic and continuous at tested boundaries"},null,2));
