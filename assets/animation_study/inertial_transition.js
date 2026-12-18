(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.InertialTransition=api;
})(globalThis,function(){
  'use strict';
  const switchTime=1;
  const wrap=a=>Math.atan2(Math.sin(a),Math.cos(a));
  // State components are x, y and unwrapped yaw in radians.
  function old(t){
    return {q:[-2+2*t,.45*Math.sin(Math.PI*t),.5*Math.sin(Math.PI*t)],
      v:[2,.45*Math.PI*Math.cos(Math.PI*t),.5*Math.PI*Math.cos(Math.PI*t)]};
  }
  function next(t){
    const u=t-switchTime;
    return {q:[.7-.7*u,.7+.35*Math.sin(2*u),2.7+.5*Math.sin(2*u)],
      v:[-.7,.7*Math.cos(2*u),Math.cos(2*u)]};
  }
  function initial(){
    const a=old(switchTime),b=next(switchTime);
    const d=a.q.map((x,i)=>i===2?wrap(x-b.q[i]):x-b.q[i]);
    return {d,v:a.v.map((x,i)=>x-b.v[i])};
  }
  // Critically damped offset and its exact derivative.
  function decay(d,v,w,t){
    if(!(w>0&&t>=0&&Number.isFinite(w)&&Number.isFinite(t)))throw Error('Invalid decay');
    const b=v+w*d,e=Math.exp(-w*t);
    return {x:(d+b*t)*e,v:(b-w*(d+b*t))*e};
  }
  function sample(t,mode='inertial',w=7){
    if(!Number.isFinite(t)||t<0||!['hard','crossfade','inertial'].includes(mode))throw Error('Invalid sample');
    if(t<switchTime)return old(t);
    const b=next(t),u=t-switchTime,init=initial();
    // Select a consistent shortest yaw branch at the switch.
    const shift=old(switchTime).q[2]-next(switchTime).q[2]-init.d[2];
    b.q[2]+=shift;
    if(mode==='hard')return b;
    if(mode==='inertial'){
      const offsets=init.d.map((d,i)=>decay(d,init.v[i],w,u));
      return {q:b.q.map((x,i)=>x+offsets[i].x),v:b.v.map((x,i)=>x+offsets[i].v)};
    }
    const a=old(t),duration=.55,s=Math.max(0,Math.min(1,u/duration));
    const h=s*s*(3-2*s),dh=6*s*(1-s)/duration;
    // Keep the old trajectory alive during the crossfade.
    return {q:a.q.map((x,i)=>x+(b.q[i]-x)*h),
      v:a.v.map((x,i)=>x+(b.v[i]-x)*h+(b.q[i]-a.q[i])*dh)};
  }
  return {switchTime,wrap,old,next,initial,decay,sample};
});
