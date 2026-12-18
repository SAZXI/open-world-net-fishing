(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.EnsembleStudy=api;
})(globalThis,function(){
  'use strict';
  const clamp=x=>Math.max(0,Math.min(1,x));
  const smooth=x=>x*x*(3-2*x);
  const actors=Array.from({length:6},(_,i)=>({id:i,dir:i<3?1:-1,row:i%3}));
  function pose(actor,time,{delay=0,lanes=false,duration=2}={}){
    if(!(duration>0&&delay>=0))throw Error('Invalid timing');
    const start=actor.dir<0?delay:0, u=clamp((time-start)/duration), p=smooth(u);
    const y=actor.row-1, lane=actor.dir>0?.3+.8*actor.row:-1.9+.8*actor.row;
    return [actor.dir*(-4+8*p),y+(lanes?Math.sin(Math.PI*u)*(lane-y):0)];
  }
  function review(options={},samples=1200){
    const duration=(options.duration||2)+(options.delay||0), diameter=options.diameter||.45;
    let min=Infinity,at=0,pair=null,overlapSamples=0;
    for(let i=0;i<=samples;i++){
      const t=duration*i/samples,points=actors.map(a=>pose(a,t,options));let collision=false;
      for(let a=0;a<points.length;a++)for(let b=a+1;b<points.length;b++){
        const d=Math.hypot(points[a][0]-points[b][0],points[a][1]-points[b][1]);
        if(d<min){min=d;at=t;pair=[a,b]}
        if(d<diameter)collision=true;
      }
      if(collision)overlapSamples++;
    }
    return {min,at,pair,overlapSamples};
  }
  return {actors,pose,review};
});
