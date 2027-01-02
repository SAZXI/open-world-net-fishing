(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.WaveLab = api;
})(globalThis, function () {
  'use strict';
  const waves = [[120,.866,.5,.48,.30],[72,.422,.906,.28,.25],
    [38,-.5,.866,.16,.20],[20,.94,-.342,.08,.15]].map(([length,x,z,weight,ratio]) => {
    const m=Math.hypot(x,z), k=2*Math.PI/length, omega=Math.sqrt(32*k);
    return {x:x/m,z:z/m,weight,ratio,k,omega,period:2*Math.PI/omega};
  });
  // Coordinates are undisplaced parameter coordinates, as in EvaluateSurface.
  function surface(x,z,t,amplitude,steepness,scale=1) {
    const aTotal=Math.max(0,amplitude)*Math.max(0,scale);
    const steep=Math.max(0,Math.min(1,steepness));
    let dx=0,dy=0,dz=0,tx=1,ty=0,tz=0,bx=0,by=0,bz=1;
    for (const w of waves) {
      const a=aTotal*w.weight, ka=w.k*a;
      const q=ka>1e-6 ? Math.min(.85,steep*w.ratio/ka) : 0;
      const phase=w.k*(w.x*x+w.z*z)-w.omega*(t%w.period);
      const s=Math.sin(phase), c=Math.cos(phase), kqa=ka*q;
      dx+=w.x*q*a*c; dy+=a*s; dz+=w.z*q*a*c;
      tx-=w.x*w.x*kqa*s; ty+=w.x*ka*c; tz-=w.x*w.z*kqa*s;
      bx-=w.x*w.z*kqa*s; by+=w.z*ka*c; bz-=w.z*w.z*kqa*s;
    }
    const nx=by*tz-bz*ty, ny=bz*tx-bx*tz, nz=bx*ty-by*tx;
    const mag=Math.hypot(nx,ny,nz)||1;
    return {dx,dy,dz,normal:[nx/mag,ny/mag,nz/mag]};
  }
  function inverse(x,z,t,a,s,scale=1) {
    let px=x,pz=z,d;
    for(let i=0;i<64;i++) {
      d=surface(px,pz,t,a,s,scale);
      const nx=x-d.dx,nz=z-d.dz;
      if(Math.hypot(nx-px,nz-pz)<1e-8) {px=nx;pz=nz;break;}
      px=nx;pz=nz;
    }
    d=surface(px,pz,t,a,s,scale);
    return {height:d.dy,residual:Math.hypot(px+d.dx-x,pz+d.dz-z)};
  }
  function height(x,z,t,a,scale=1) {
    const total=Math.max(0,a)*Math.max(0,scale);
    let y=0;
    for(const w of waves) y+=total*w.weight*Math.sin(w.k*(w.x*x+w.z*z)-w.omega*(t%w.period));
    return y;
  }
  return {waves,surface,inverse,height};
});
