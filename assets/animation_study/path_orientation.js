(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.PathOrientation=api;
})(globalThis,function(){
  'use strict';
  const add=(a,b)=>a.map((v,i)=>v+b[i]),sub=(a,b)=>a.map((v,i)=>v-b[i]);
  const scale=(a,s)=>a.map(v=>v*s),dot=(a,b)=>a.reduce((n,v,i)=>n+v*b[i],0);
  const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
  const norm=a=>Math.hypot(...a);
  function unit(a){const n=norm(a);if(n<1e-12)throw Error('Zero direction');return scale(a,1/n);}
  function rotate(v,axis,angle){
    const c=Math.cos(angle),s=Math.sin(angle);
    return add(add(scale(v,c),scale(cross(axis,v),s)),scale(axis,dot(axis,v)*(1-c)));
  }
  function perpendicular(t,up=[0,0,1]){
    let n=sub(up,scale(t,dot(up,t)));
    if(norm(n)<1e-8){
      const axes=[[1,0,0],[0,1,0],[0,0,1]].sort((a,b)=>Math.abs(dot(a,t))-Math.abs(dot(b,t)));
      n=sub(axes[0],scale(t,dot(axes[0],t)));
    }
    return unit(n);
  }
  function transport(n,a,b){
    const axis=cross(a,b),s=norm(axis),c=Math.max(-1,Math.min(1,dot(a,b)));
    let next=s>1e-10?rotate(n,scale(axis,1/s),Math.atan2(s,c)):
      c<0?rotate(n,unit(n),Math.PI):n;
    return perpendicular(b,next);
  }
  function signedAngle(a,b,axis){return Math.atan2(dot(axis,cross(a,b)),dot(a,b));}
  function curve(kind,u){
    if(kind==='vertical')return {p:[Math.cos(u)*2,0,Math.sin(u)*2],t:unit([-Math.sin(u),0,Math.cos(u)])};
    if(kind!=='knot')throw Error('Unknown path');
    const r=2+.65*Math.cos(3*u),dr=-1.95*Math.sin(3*u),c=Math.cos(2*u),s=Math.sin(2*u);
    return {p:[r*c,r*s,.85*Math.sin(3*u)],
      t:unit([dr*c-2*r*s,dr*s+2*r*c,2.55*Math.cos(3*u)])};
  }
  function frames(kind='knot',mode='closed',steps=240){
    if(!['fixed','transport','closed'].includes(mode)||!Number.isInteger(steps)||steps<8)throw Error('Invalid settings');
    const f=[];let length=0;
    for(let i=0;i<=steps;i++){
      const {p,t}=curve(kind,2*Math.PI*i/steps);
      if(i)length+=norm(sub(p,f[i-1].p));
      const n=mode==='fixed'?perpendicular(t):i?transport(f[i-1].n,f[i-1].t,t):perpendicular(t);
      f.push({p,t,n,distance:length});
    }
    const correction=signedAngle(f.at(-1).n,f[0].n,f[0].t);
    for(const frame of f){
      if(mode==='closed')frame.n=unit(rotate(frame.n,frame.t,correction*frame.distance/length));
      frame.b=unit(cross(frame.t,frame.n));
    }
    return {frames:f,length,correction};
  }
  return {add,sub,scale,dot,cross,norm,unit,rotate,perpendicular,transport,signedAngle,curve,frames};
});
