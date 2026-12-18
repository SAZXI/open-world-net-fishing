/* Stylized sagittal leg IK and world-space foot contacts for a quadruped. */
(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;else root.Quadruped=api;
})(globalThis,function(){
  'use strict';
  const gaits={
    walk:{duty:.68,offsets:[0,.25,.5,.75]},
    trot:{duty:.42,offsets:[0,.5,.5,0]},
    pace:{duty:.42,offsets:[0,0,.5,.5]},
    gallop:{duty:.28,offsets:[0,.12,.45,.58]}
  };
  // Leg order is left hind, left fore, right hind, right fore.
  const legs=[{id:'LH',x:-.48,y:.24,bend:1},{id:'LF',x:.48,y:.24,bend:-1},
    {id:'RH',x:-.48,y:-.24,bend:1},{id:'RF',x:.48,y:-.24,bend:-1}];
  const smooth=t=>t*t*(3-2*t);
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
  const cross=(a,b,c)=>(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);
  function hull(points){
    const p=points.map(v=>v.slice()).sort((a,b)=>a[0]-b[0]||a[1]-b[1]);
    if(p.length<2)return p;
    const half=a=>{const h=[];for(const v of a){while(h.length>1&&cross(h.at(-2),h.at(-1),v)<=0)h.pop();h.push(v);}return h;};
    const a=half(p),b=half(p.slice().reverse());return a.slice(0,-1).concat(b.slice(0,-1));
  }
  function contains(poly,p){
    return poly.length>=3&&poly.every((v,i)=>cross(v,poly[(i+1)%poly.length],p)>=-1e-9);
  }
  function ik(hip,foot,bend,upper=.48,lower=.48){
    const dx=foot[0]-hip[0],dz=foot[1]-hip[1],d=Math.hypot(dx,dz);
    const ux=d>1e-10?dx/d:0,uz=d>1e-10?dz/d:-1;
    const r=clamp(d,Math.abs(upper-lower)+1e-9,upper+lower);
    const along=(upper*upper-lower*lower+r*r)/(2*r);
    const side=Math.sqrt(Math.max(0,upper*upper-along*along))*bend;
    const knee=[hip[0]+ux*along-uz*side,hip[1]+uz*along+ux*side];
    const end=[hip[0]+ux*r,hip[1]+uz*r];
    return {knee,end,error:Math.hypot(end[0]-foot[0],end[1]-foot[1])};
  }
  function sample(time,{gait='walk',speed=1.2,period=.7}={}){
    if(!Number.isFinite(time)||!Object.hasOwn(gaits,gait)||!Number.isFinite(speed)||speed<0||
      !Number.isFinite(period)||period<=0)throw Error('Invalid gait parameters');
    const g=gaits[gait],cycle=time/period,phase=2*Math.PI*cycle;
    const root=[speed*time,.025*Math.sin(phase)];
    const bob=gait==='walk'?.018:.035;
    const z=.74+bob*Math.cos(2*phase),pitch=(gait==='walk'?.035:.09)*Math.sin(phase);
    const result=legs.map((leg,i)=>{
      const c=cycle-g.offsets[i],index=Math.floor(c),p=c-index;
      const start=(index+g.offsets[i])*period;
      const anchor=speed*(start+g.duty*period/2)+leg.x;
      const planted=p<g.duty,u=planted?0:(p-g.duty)/(1-g.duty);
      const x=anchor+speed*period*smooth(u),lift=planted?0:.16*Math.sin(Math.PI*u)**2;
      const hip=[root[0]+leg.x*Math.cos(pitch),z+leg.x*Math.sin(pitch)];
      const foot=[x,lift],solution=ik(hip,foot,leg.bend);
      return {...leg,phase:p,planted,anchor,hip,foot,...solution};
    });
    const support=hull(result.filter(l=>l.planted&&l.error<1e-6).map(l=>[l.foot[0],l.y]));
    return {root,z,pitch,legs:result,support,insideSupport:contains(support,root)};
  }
  return {gaits,legs,hull,contains,ik,sample};
});
