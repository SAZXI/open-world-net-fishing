// CPU evaluation of common shader masks in normalized UV coordinates.
const fractShader=x=>x-Math.floor(x);
const modShader=(x,n)=>((x%n)+n)%n;
function smoothShader(a,b,x) {
  const t=Math.max(0,Math.min(1,(x-a)/(b-a)));
  return t*t*(3-2*t);
}
function hashShader(x,y,seed=0) {
  return fractShader(Math.sin(x*127.1+y*311.7+seed*74.7)*43758.5453);
}
function noiseShader(u,v,period) {
  const x=u*period,y=v*period,ix=Math.floor(x),iy=Math.floor(y);
  const fx=x-ix,fy=y-iy;
  const sx=fx*fx*(3-2*fx),sy=fy*fy*(3-2*fy);
  const h=(a,b)=>hashShader(modShader(a,period),modShader(b,period));
  const lo=h(ix,iy)*(1-sx)+h(ix+1,iy)*sx;
  const hi=h(ix,iy+1)*(1-sx)+h(ix+1,iy+1)*sx;
  return lo*(1-sy)+hi*sy;
}
function fbmShader(u,v) {
  let sum=0,amp=1,weight=0;
  for(let p=4;p<=32;p*=2) {
    sum+=amp*noiseShader(u,v,p); weight+=amp; amp*=.5;
  }
  return sum/weight;
}
function cellShader(u,v,time=0) {
  const period=8,x=u*period,y=v*period,ix=Math.floor(x),iy=Math.floor(y);
  let first=Infinity,second=Infinity;
  for(let j=-1;j<=1;j++) for(let i=-1;i<=1;i++) {
    const cx=ix+i,cy=iy+j,wx=modShader(cx,period),wy=modShader(cy,period);
    const hx=hashShader(wx,wy,1),hy=hashShader(wx,wy,2);
    const dx=cx+.5+.35*Math.sin(hx*6.283185+time)-x;
    const dy=cy+.5+.35*Math.sin(hy*6.283185+time*1.17)-y;
    const d=dx*dx+dy*dy;
    if(d<first) {second=first;first=d;} else if(d<second) second=d;
  }
  return Math.sqrt(second)-Math.sqrt(first);
}
function shadeStudy(mode,u,v,time,threshold,width,warp) {
  if(mode==="noise") return [fbmShader(u+time*.03,v),0];
  if(mode==="dissolve") {
    const n=fbmShader(u+time*.015,v);
    const visible=smoothShader(threshold-width,threshold+width,n);
    const edge=1-smoothShader(0,width*2,Math.abs(n-threshold));
    return [visible,edge];
  }
  if(mode==="caustics") {
    const du=warp*(noiseShader(u+time*.04,v,4)-.5);
    const dv=warp*(noiseShader(u,v-time*.04,4)-.5);
    const d=cellShader(u+du,v+dv,time);
    return [1-smoothShader(0,width*2,d),0];
  }
  if(mode==="ring") {
    const x=fractShader(u)-.5,y=fractShader(v)-.5;
    const d=Math.abs(Math.hypot(x,y)-threshold*.65);
    return [1-smoothShader(width*.3,width,d),0];
  }
  const n=fbmShader(u+warp*(noiseShader(u,v,4)-.5),v-time*.08);
  return [smoothShader(threshold-width,threshold+width,n),0];
}
if(typeof module!=="undefined" && module.exports) {
  module.exports={noiseShader,fbmShader,cellShader,shadeStudy,smoothShader};
}
