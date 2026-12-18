(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.FootRoll=api;
})(globalThis,function(){
  'use strict';
  const heel=[-.12,-.1],toe=[.22,-.1],rad=d=>d*Math.PI/180;
  const add=(a,b)=>[a[0]+b[0],a[1]+b[1]],sub=(a,b)=>[a[0]-b[0],a[1]-b[1]];
  const rotate=(p,a)=>[p[0]*Math.cos(a)-p[1]*Math.sin(a),p[0]*Math.sin(a)+p[1]*Math.cos(a)];
  const smooth=t=>t*t*(3-2*t),mix=(a,b,t)=>a+(b-a)*t;
  function pivot(base,local,angle){
    const anchor=[base+local[0],0],ankle=sub(anchor,rotate(local,angle));
    return {ankle,angle,anchor};
  }
  const point=(pose,p)=>add(pose.ankle,rotate(p,pose.angle));
  function sample(phase,stride=1.2){
    if(!(stride>0))throw Error('Positive stride required');
    const t=Math.max(0,Math.min(1,phase));
    if(t<.15)return {...pivot(0,heel,rad(20)*(1-smooth(t/.15))),contact:'heel'};
    if(t<.55)return {ankle:[0,.1],angle:0,contact:'flat'};
    if(t<.68)return {...pivot(0,toe,rad(-35)*smooth((t-.55)/.13)),contact:'toe'};
    const u=(t-.68)/.32,w=smooth(u),a=pivot(0,toe,rad(-35)),b=pivot(stride,heel,rad(20));
    const pose={ankle:[mix(a.ankle[0],b.ankle[0],w),mix(a.ankle[1],b.ankle[1],w)+.18*Math.sin(Math.PI*u)**2],
      angle:mix(a.angle,b.angle,w),contact:'swing'};
    const floor=Math.min(point(pose,heel)[1],point(pose,toe)[1]);
    if(floor<0)pose.ankle[1]-=floor;
    return pose;
  }
  return {heel,toe,rotate,point,pivot,sample};
});
