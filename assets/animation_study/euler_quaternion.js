(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.EulerStudy=api;
})(globalThis,function(){
  'use strict';
  const orders=['XYZ','XZY','YXZ','YZX','ZXY','ZYX'],basis=[[1,0,0],[0,1,0],[0,0,1]];
  const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0),norm=a=>Math.hypot(...a);
  const scale=(a,k)=>a.map(v=>v*k),unit=a=>scale(a,1/norm(a));
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x)),rad=d=>d*Math.PI/180;
  function mul(a,b){
    const [x,y,z,w]=a,[i,j,k,r]=b;
    return unit([w*i+x*r+y*k-z*j,w*j-x*k+y*r+z*i,w*k+x*j-y*i+z*r,w*r-x*i-y*j-z*k]);
  }
  const inv=q=>[-q[0],-q[1],-q[2],q[3]];
  function axis(i,angle){const v=scale(basis[i],Math.sin(angle/2));return [...v,Math.cos(angle/2)]}
  function rotate(q,v){
    const [x,y,z,w]=q,[a,b,c]=v,tx=2*(y*c-z*b),ty=2*(z*a-x*c),tz=2*(x*b-y*a);
    return [a+w*tx+y*tz-z*ty,b+w*ty+z*tx-x*tz,c+w*tz+x*ty-y*tx];
  }
  function indices(order){
    if(!orders.includes(order))throw Error('Invalid Euler order');
    return [...order].map(c=>'XYZ'.indexOf(c));
  }
  // Angles are stored in XYZ component order, in radians.
  function quaternion(angles,order='XYZ'){
    if(angles.length!==3||!angles.every(Number.isFinite))throw Error('Invalid angles');
    return indices(order).reduce((q,i)=>mul(axis(i,angles[i]),q),[0,0,0,1]);
  }
  function axes(angles,order='XYZ'){
    const [a,b,c]=indices(order),last=axis(c,angles[c]),middle=axis(b,angles[b]);
    return [rotate(mul(last,middle),basis[a]),rotate(last,basis[b]),basis[c].slice()];
  }
  function slerp(a,b,t){
    a=unit(a);b=unit(b);let d=dot(a,b);
    if(d<0){b=scale(b,-1);d=-d}
    d=clamp(d,-1,1);t=clamp(t,0,1);
    if(d>.9995)return unit(a.map((v,i)=>v+(b[i]-v)*t));
    const theta=Math.acos(d),s=Math.sin(theta);
    return unit(a.map((v,i)=>(v*Math.sin((1-t)*theta)+b[i]*Math.sin(t*theta))/s));
  }
  function distance(a,b){
    const q=mul(inv(unit(a)),unit(b));return 2*Math.atan2(norm(q.slice(0,3)),Math.abs(q[3]));
  }
  function example(mode,order,middle=90,delta=60){
    const [a,b,c]=indices(order),start=[0,0,0],end=[0,0,0];
    if(mode==='lock'){
      start[a]=rad(25);start[b]=rad(middle);start[c]=rad(-15);
      const atLock=start.slice();atLock[b]=rad(middle<0?-90:90);
      const ax=axes(atLock,order),sign=dot(ax[0],ax[2])>=0?1:-1;
      end.splice(0,3,...start);end[a]+=rad(delta);end[c]-=sign*rad(delta);
    }else if(mode==='wrap'){start[c]=rad(170);end[c]=rad(-170);}
    else if(mode==='spin'){end[c]=rad(360);}
    else throw Error('Invalid example');
    return {start,end};
  }
  function sample(pair,order,t){
    t=clamp(t,0,1);
    const angles=pair.start.map((v,i)=>v+(pair.end[i]-v)*t);
    const euler=quaternion(angles,order),spherical=slerp(quaternion(pair.start,order),quaternion(pair.end,order),t);
    const ax=axes(angles,order);
    return {angles,euler,spherical,axisAlignment:Math.abs(dot(ax[0],ax[2])),
      difference:distance(euler,spherical),axes:ax};
  }
  return {orders,basis,rad,dot,rotate,quaternion,axes,slerp,distance,example,sample};
});
