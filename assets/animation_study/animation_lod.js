(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.AnimationLOD=api;
})(globalThis,function(){
  'use strict';
  const rates=[60,30,15,5], edges=[12,35,75];
  function tier(depth,previous=null,band=.1){
    if(!(depth>0&&band>=0&&band<1))throw Error('Invalid depth or hysteresis');
    if(previous===null)return edges.filter(e=>depth>=e).length;
    if(!Number.isInteger(previous)||previous<0||previous>3)throw Error('Invalid tier');
    let t=previous;
    while(t<3&&depth>=edges[t]*(1+band))t++;
    while(t>0&&depth<edges[t-1]*(1-band))t--;
    return t;
  }
  const angle=t=>.45*Math.sin(4*Math.PI*t)+.12*Math.sin(8*Math.PI*t);
  const mix=(a,b,t)=>a+(b-a)*t;
  function pixels(theta,depth,focal=700,length=.8){return focal*length*Math.sin(theta)/depth;}
  // A known clip can be sampled ahead of time for interpolation.
  function sample(tick,rate,phase=0,interpolate=true){
    const step=60/rate;
    if(!Number.isInteger(step)||step<1)throw Error('Rate must divide 60');
    const start=Math.floor((tick+phase)/step)*step-phase, alpha=(tick-start)/step;
    const a=angle(start/60);
    return interpolate?mix(a,angle((start+step)/60),alpha):a;
  }
  function player(){
    const cache=new Map();let evaluations=0;
    function read(t){
      if(!cache.has(t)){cache.set(t,angle(t/60));evaluations++;}
      return cache.get(t);
    }
    return {sample(tick,rate,phase=0,interpolate=true){
      const step=60/rate;
      if(!Number.isInteger(step)||step<1)throw Error('Rate must divide 60');
      const start=Math.floor((tick+phase)/step)*step-phase;
      const a=read(start),b=interpolate&&step>1?read(start+step):a;
      for(const key of cache.keys())if(key<start||key>start+step)cache.delete(key);
      return mix(a,b,(tick-start)/step);
    },get evaluations(){return evaluations}};
  }
  function study({count=300,frames=240,lod=true,interpolate=true,cull=true}={}){
    let evaluations=0,visible=0,sum=0,max=0;const errors=[];
    for(let id=0;id<count;id++){
      const depth=3+97*((id*73)%count)/count;
      const horizontal=(((id*137)%count)/count*2-1)*1.5;
      if(cull&&Math.abs(horizontal)>1+.8/depth)continue;
      visible++;
      const rate=lod?rates[tier(depth)]:60, step=60/rate, phase=id%step;
      const playback=player();
      for(let frame=0;frame<frames;frame++){
        const actual=angle(frame/60),approx=playback.sample(frame,rate,phase,interpolate);
        const error=Math.abs(pixels(actual,depth)-pixels(approx,depth));
        errors.push(error);sum+=error;max=Math.max(max,error);
      }
      evaluations+=playback.evaluations;
    }
    errors.sort((a,b)=>a-b);
    return {evaluations,visible,mean:errors.length?sum/errors.length:0,max,
      p95:errors.length?errors[Math.floor((errors.length-1)*.95)]:0};
  }
  return {rates,edges,tier,angle,pixels,sample,player,study};
});
