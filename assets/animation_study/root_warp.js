(function(root,factory){
  const api=factory(typeof module==='object'&&module.exports?require('./motion_math'):root.MotionMath);
  if(typeof module==='object'&&module.exports)module.exports=api;else root.RootWarp=api;
})(globalThis,function(M){
  'use strict';
  const wrap=a=>Math.atan2(Math.sin(a),Math.cos(a));
  const smoother=t=>{t=M.clamp(t,0,1);return t*t*t*(10+t*(-15+6*t));};
  const rotate=(p,a)=>[p[0]*Math.cos(a)-p[1]*Math.sin(a),p[0]*Math.sin(a)+p[1]*Math.cos(a)];
  const add=(a,b)=>a.map((v,i)=>v+b[i]);
  const sub=(a,b)=>a.map((v,i)=>v-b[i]);
  function warp(source,target,start=0.2){
    if(!(start>=0&&start<1))throw Error('Invalid warp start');
    const end=source(1), correction=sub(target.p,end.p), turn=wrap(target.yaw-end.yaw);
    return u=>{
      const t=M.clamp(u,0,1), w=smoother((t-start)/(1-start)), base=source(t);
      return {p:add(base.p,correction.map(v=>v*w)),yaw:base.yaw+turn*w};
    };
  }
  function lockPoint(root,worldPoint,a,b,bend=1){
    const local=rotate(sub(worldPoint,root.p),-root.yaw);
    const ik=M.twoBone(local[0],local[1],a,b,bend);
    return {reachable:ik.reachable,world:add(root.p,rotate(ik.end,root.yaw)),angles:[ik.shoulder,ik.elbow]};
  }
  function source(u){
    return {p:[2*u,0.25*Math.sin(Math.PI*u)],yaw:Math.atan2(0.25*Math.PI*Math.cos(Math.PI*u),2)};
  }
  return {wrap,smoother,rotate,add,sub,warp,lockPoint,source};
});
