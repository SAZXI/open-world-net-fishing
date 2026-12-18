// A small 2D incompressible grid solver for visual study.
class FluidStudy {
  constructor(n=64) {
    this.n=n; this.stride=n+2;
    const make=()=>new Float64Array(this.stride*this.stride);
    this.u=make(); this.v=make(); this.d=make();
    this.u0=make(); this.v0=make(); this.d0=make();
    this.p=make(); this.div=make();
  }
  ix(x,y) { return x+this.stride*y; }
  boundary(b,a) {
    const n=this.n, s=this.stride;
    for(let i=1;i<=n;i++) {
      a[this.ix(0,i)]=b===1 ? -a[this.ix(1,i)] : a[this.ix(1,i)];
      a[this.ix(n+1,i)]=b===1 ? -a[this.ix(n,i)] : a[this.ix(n,i)];
      a[this.ix(i,0)]=b===2 ? -a[this.ix(i,1)] : a[this.ix(i,1)];
      a[this.ix(i,n+1)]=b===2 ? -a[this.ix(i,n)] : a[this.ix(i,n)];
    }
    a[0]=.5*(a[1]+a[s]); a[n+1]=.5*(a[n]+a[n+1+s]);
    a[(n+1)*s]=.5*(a[n*s]+a[(n+1)*s+1]);
    a[(n+1)*s+n+1]=.5*(a[n*s+n+1]+a[(n+1)*s+n]);
  }
  diffuse(b,out,src,a,iterations=12) {
    const n=this.n,s=this.stride;
    out.set(src);
    for(let k=0;k<iterations;k++) {
      for(let y=1;y<=n;y++) for(let x=1;x<=n;x++) {
        const i=x+s*y;
        out[i]=(src[i]+a*(out[i-1]+out[i+1]+out[i-s]+out[i+s]))/(1+4*a);
      }
      this.boundary(b,out);
    }
  }
  project(u,v,iterations=45) {
    const n=this.n,s=this.stride,p=this.p,d=this.div;
    p.fill(0); d.fill(0);
    for(let y=1;y<=n;y++) for(let x=1;x<=n;x++) {
      const i=x+s*y;
      d[i]=-.5*(u[i+1]-u[i-1]+v[i+s]-v[i-s]);
    }
    this.boundary(0,d);
    for(let k=0;k<iterations;k++) {
      for(let y=1;y<=n;y++) for(let x=1;x<=n;x++) {
        const i=x+s*y;
        p[i]=(d[i]+p[i-1]+p[i+1]+p[i-s]+p[i+s])*.25;
      }
      this.boundary(0,p);
    }
    for(let y=1;y<=n;y++) for(let x=1;x<=n;x++) {
      const i=x+s*y;
      u[i]-=.5*(p[i+1]-p[i-1]);
      v[i]-=.5*(p[i+s]-p[i-s]);
    }
    this.boundary(1,u); this.boundary(2,v);
  }
  advect(b,out,src,u,v,dt) {
    const n=this.n,s=this.stride;
    for(let y=1;y<=n;y++) for(let x=1;x<=n;x++) {
      const i=x+s*y;
      const px=Math.max(.5,Math.min(n+.5,x-dt*u[i]));
      const py=Math.max(.5,Math.min(n+.5,y-dt*v[i]));
      const x0=Math.floor(px),y0=Math.floor(py),fx=px-x0,fy=py-y0;
      const j=x0+s*y0;
      out[i]=(1-fy)*((1-fx)*src[j]+fx*src[j+1])
        +fy*((1-fx)*src[j+s]+fx*src[j+s+1]);
    }
    this.boundary(b,out);
  }
  inject(x,y,dx,dy,amount=1) {
    const n=this.n;
    for(let yy=Math.max(1,Math.floor(y-2));yy<=Math.min(n,Math.ceil(y+2));yy++)
      for(let xx=Math.max(1,Math.floor(x-2));xx<=Math.min(n,Math.ceil(x+2));xx++) {
        const w=Math.max(0,1-Math.hypot(xx-x,yy-y)/3);
        const i=this.ix(xx,yy);
        this.d[i]=Math.min(4,this.d[i]+w*amount);
        this.u[i]+=w*dx; this.v[i]+=w*dy;
      }
  }
  step(dt,viscosity=2,diffusion=.5,buoyancy=18) {
    const n=this.n,s=this.stride;
    for(let y=1;y<=n;y++) for(let x=1;x<=n;x++) {
      const i=x+s*y;
      this.v[i]-=buoyancy*this.d[i]*dt;
    }
    this.diffuse(1,this.u0,this.u,dt*viscosity);
    this.diffuse(2,this.v0,this.v,dt*viscosity);
    this.project(this.u0,this.v0);
    this.advect(1,this.u,this.u0,this.u0,this.v0,dt);
    this.advect(2,this.v,this.v0,this.u0,this.v0,dt);
    this.project(this.u,this.v);
    this.diffuse(0,this.d0,this.d,dt*diffusion);
    this.advect(0,this.d,this.d0,this.u,this.v,dt);
    for(let i=0;i<this.d.length;i++) this.d[i]*=.995;
  }
  divergence() {
    let sum=0, n=this.n,s=this.stride;
    for(let y=2;y<n;y++) for(let x=2;x<n;x++) {
      const i=x+s*y;
      sum+=Math.pow(.5*(this.u[i+1]-this.u[i-1]+this.v[i+s]-this.v[i-s]),2);
    }
    return Math.sqrt(sum/((n-2)*(n-2)));
  }
}
if(typeof module!=="undefined" && module.exports) module.exports={FluidStudy};
