(function(root,factory){
  const api=factory(typeof module==='object'&&module.exports?require('./double_support.js'):root.DoubleSupport);
  if(typeof module==='object'&&module.exports)module.exports=api;else root.KneeLimitedSupport=api;
})(globalThis,function(M){
  'use strict';
  const {add,sub,scale,dot,norm}=M,eps=1e-8;
  function range(upper,lower,minFlex,maxFlex){
    if(![upper,lower,minFlex,maxFlex].every(Number.isFinite)||upper<=0||lower<=0||
      minFlex<0||maxFlex>Math.PI||minFlex>maxFlex)throw Error('Invalid knee limits');
    const distance=a=>Math.sqrt(Math.max(0,upper**2+lower**2+2*upper*lower*Math.cos(a)));
    return [distance(maxFlex),distance(minFlex)];
  }
  function unit(v,fallback=[1,0,0]){const n=norm(v);return n>1e-12?scale(v,1/n):fallback.slice();}
  function perp(u){
    const a=[0,0,0];a[u.map(Math.abs).indexOf(Math.min(...u.map(Math.abs)))]=1;
    return unit(sub(a,scale(u,dot(a,u))));
  }
  function project(p,c,ranges){
    if(p.length!==3||c.length!==2||c.some(v=>v.length!==3)||ranges.length!==2||
      ranges.some(r=>r.length!==2||r[0]<0||r[1]<r[0])||
      ![...p,...c.flat(),...ranges.flat()].every(Number.isFinite))throw Error('Invalid shell problem');
    const d=norm(sub(c[1],c[0])),[a,b]=ranges;
    if(d>a[1]+b[1]+eps||d<Math.max(0,a[0]-b[1],b[0]-a[1])-eps)
      return {feasible:false,position:null};
    const valid=q=>c.every((v,i)=>{const n=norm(sub(q,v));return n>=ranges[i][0]-eps&&n<=ranges[i][1]+eps;});
    const candidates=[];
    const offer=(q,active)=>{if(valid(q))candidates.push({position:q,active,distance:norm(sub(q,p))});};
    offer(p.slice(),'none');
    for(let i=0;i<2;i++)for(let k=0;k<2;k++){
      const radius=ranges[i][k],direction=unit(sub(p,c[i]));
      offer(add(c[i],scale(direction,radius)),'shell '+i+' boundary '+k);
    }
    if(d>1e-12){
      const u=scale(sub(c[1],c[0]),1/d);
      for(const r of a)for(const s of b){
        if(d>r+s+eps||d<Math.abs(r-s)-eps)continue;
        const along=(r*r-s*s+d*d)/(2*d),center=add(c[0],scale(u,along));
        const radius=Math.sqrt(Math.max(0,r*r-along*along));
        const v=sub(p,center),side=sub(v,scale(u,dot(v,u)));
        offer(add(center,scale(unit(side,perp(u)),radius)),'both boundaries');
      }
    }
    if(!candidates.length)return {feasible:false,position:null};
    candidates.sort((x,y)=>x.distance-y.distance);
    return {feasible:true,...candidates[0]};
  }
  function flex(distance,upper,lower){
    return Math.acos(Math.max(-1,Math.min(1,(distance**2-upper**2-lower**2)/(2*upper*lower))));
  }
  return {range,project,flex};
});
