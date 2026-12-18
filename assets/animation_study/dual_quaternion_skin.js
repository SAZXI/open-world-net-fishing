/* Rigid dual-quaternion skinning. Quaternions are [x,y,z,w]. */
(function(root,factory){
  const api=factory(typeof module==='object'&&module.exports?require('./rotation_inertia.js'):root.RotationInertia);
  if(typeof module==='object'&&module.exports)module.exports=api;else root.DualQuaternionSkin=api;
})(globalThis,function(Q){
  'use strict';
  const conjugate=q=>[-q[0],-q[1],-q[2],q[3]];
  function rigid(rotation,translation){
    const real=Q.unit(rotation);
    const dual=Q.scale(Q.mul([...translation,0],real),.5);
    return {real,dual};
  }
  function blend(transforms,weights){
    if(!transforms.length||transforms.length!==weights.length||
      weights.some(w=>!Number.isFinite(w)||w<0)||!weights.some(w=>w>0))throw Error('Invalid weights');
    const ref=transforms[weights.findIndex(w=>w>0)].real;
    let real=[0,0,0,0],dual=[0,0,0,0];
    transforms.forEach((t,i)=>{
      const w=weights[i]*(Q.dot(ref,t.real)<0?-1:1);
      real=Q.add(real,Q.scale(t.real,w));dual=Q.add(dual,Q.scale(t.dual,w));
    });
    const n=Q.norm(real);
    if(n<1e-10)throw Error('Degenerate rotation blend');
    real=Q.scale(real,1/n);dual=Q.scale(dual,1/n);
    dual=Q.sub(dual,Q.scale(real,Q.dot(real,dual)));
    return {real,dual};
  }
  function transform(t,p){
    const r=Q.rotate(t.real,p);
    const translation=Q.scale(Q.mul(t.dual,conjugate(t.real)).slice(0,3),2);
    return Q.add(r,translation);
  }
  function linear(transforms,weights,p){
    const sum=weights.reduce((a,b)=>a+b,0);
    if(!(sum>0))throw Error('Invalid weights');
    return transforms.reduce((v,t,i)=>Q.add(v,Q.scale(transform(t,p),weights[i]/sum)),[0,0,0]);
  }
  return {rigid,blend,transform,linear};
});
