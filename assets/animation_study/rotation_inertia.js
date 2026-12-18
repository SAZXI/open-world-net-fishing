(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.RotationInertia=api;
})(globalThis,function(){
  'use strict';
  const add=(a,b)=>a.map((v,i)=>v+b[i]),sub=(a,b)=>a.map((v,i)=>v-b[i]);
  const scale=(a,s)=>a.map(v=>v*s),dot=(a,b)=>a.reduce((n,v,i)=>n+v*b[i],0);
  const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
  const norm=a=>Math.hypot(...a);
  function unit(a){const n=norm(a);if(n<1e-12)throw Error('Zero vector');return scale(a,1/n);}
  // Quaternions use [x,y,z,w], active rotations, and left multiplication.
  function mul(a,b){
    const av=a.slice(0,3),bv=b.slice(0,3);
    return [...add(add(scale(bv,a[3]),scale(av,b[3])),cross(av,bv)),a[3]*b[3]-dot(av,bv)];
  }
  const inverse=q=>{const n=dot(q,q);if(n<1e-15)throw Error('Zero quaternion');return scale([-q[0],-q[1],-q[2],q[3]],1/n);};
  function exp(r){
    const t=norm(r),k=t<1e-7?.5-t*t/48:Math.sin(t/2)/t;
    return [...scale(r,k),Math.cos(t/2)];
  }
  function log(q){
    q=scale(q,1/norm(q));if(q[3]<0)q=scale(q,-1);
    const v=q.slice(0,3),s=norm(v);
    return scale(v,s<1e-9?2:2*Math.atan2(s,q[3])/s);
  }
  const rotate=(q,v)=>mul(mul(q,[...v,0]),inverse(q)).slice(0,3);
  function jacobian(r,v){
    const t=norm(r),a=t<1e-5?.5-t*t/24:(1-Math.cos(t))/(t*t);
    const b=t<1e-5?1/6-t*t/120:(t-Math.sin(t))/(t*t*t);
    return add(v,add(scale(cross(r,v),a),scale(cross(r,cross(r,v)),b)));
  }
  function inverseJacobian(r,v){
    const t=norm(r),a=t<1e-5?1/12+t*t/720:(1-.5*t/Math.tan(.5*t))/(t*t);
    return add(v,add(scale(cross(r,v),-.5),scale(cross(r,cross(r,v)),a)));
  }
  function motion(t,which){
    const axis=unit(which==='old'?[.3,1,.4]:[1,-.2,.6]);
    const speed=which==='old'?1.8:-1.1;
    const start=which==='old'?exp([.2,-.4,.1]):exp([1.4,.8,-.5]);
    return {q:mul(exp(scale(axis,speed*t)),start),omega:scale(axis,speed)};
  }
  function initial(){
    const a=motion(0,'old'),b=motion(0,'next');
    const r=log(mul(a.q,inverse(b.q)));
    const dr=inverseJacobian(r,sub(a.omega,rotate(exp(r),b.omega)));
    return {r,dr,naive:sub(a.omega,b.omega)};
  }
  function sample(t,mode='exact',rate=7){
    if(!Number.isFinite(t)||!(rate>0&&Number.isFinite(rate))||!['hard','naive','exact'].includes(mode))
      throw Error('Invalid sample');
    if(t<0)return motion(t,'old');
    const b=motion(t,'next');
    if(mode==='hard')return b;
    const init=initial(),v=mode==='exact'?init.dr:init.naive;
    const c=add(v,scale(init.r,rate)),e=Math.exp(-rate*t);
    const r=scale(add(init.r,scale(c,t)),e);
    const dr=scale(sub(c,scale(add(init.r,scale(c,t)),rate)),e);
    const correction=exp(r);
    return {q:mul(correction,b.q),omega:add(jacobian(r,dr),rotate(correction,b.omega))};
  }
  return {add,sub,scale,dot,cross,norm,unit,mul,inverse,exp,log,rotate,jacobian,inverseJacobian,motion,initial,sample};
});
