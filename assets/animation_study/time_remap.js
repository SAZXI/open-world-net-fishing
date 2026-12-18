(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;
  else root.TimeRemap=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
  function make(knots,duration,sourceDuration){
    if(!Array.isArray(knots)||knots.length<2||!Number.isFinite(duration)||duration<=0||
      !Number.isFinite(sourceDuration)||sourceDuration<=0)throw Error('Invalid duration or knots.');
    const k=Array.from(knots,p=>{
      if(!p||!Number.isFinite(p.u)||!Number.isFinite(p.v)||p.v<0)throw Error('Invalid speed.');
      return {u:p.u,v:p.v};
    });
    if(k[0].u!==0||k.at(-1).u!==1)throw Error('Knots must span zero to one.');
    let area=0;
    const segments=[];
    for(let i=1;i<k.length;i++){
      const a=k[i-1],b=k[i],width=b.u-a.u;
      if(width<=0)throw Error('Knot times must increase.');
      const amount=width*(a.v+b.v)/2;
      segments.push({u:a.u,width,v:a.v,slope:(b.v-a.v)/width,start:area,amount});
      area+=amount;
    }
    if(!(area>0)||!Number.isFinite(area))throw Error('At least one speed must be positive.');
    return {segments,area,duration,sourceDuration};
  }
  function integral(map,u){
    const t=clamp(u,0,1);
    if(t===1)return map.area;
    const s=map.segments.find(x=>t<=x.u+x.width);
    const d=t-s.u;
    return s.start+s.v*d+.5*s.slope*d*d;
  }
  function sourceAt(map,output){
    if(!Number.isFinite(output))throw Error('Invalid time.');
    return map.sourceDuration*integral(map,output/map.duration)/map.area;
  }
  function speedAt(map,output){
    if(!Number.isFinite(output))throw Error('Invalid time.');
    const u=clamp(output/map.duration,0,1);
    const s=map.segments.find(x=>u<=x.u+x.width)||map.segments.at(-1);
    return Math.max(0,s.v+s.slope*(u-s.u))*map.sourceDuration/(map.duration*map.area);
  }
  function outputAt(map,source){
    if(!Number.isFinite(source))throw Error('Invalid time.');
    const target=clamp(source/map.sourceDuration,0,1)*map.area;
    if(target===0)return 0;
    for(const s of map.segments){
      if(target<=s.start+s.amount+1e-12*map.area){
        const a=clamp(target-s.start,0,s.amount);
        if(a===0)return s.u*map.duration;
        const root=Math.sqrt(Math.max(0,s.v*s.v+2*s.slope*a));
        const d=2*a/(s.v+root);
        return (s.u+clamp(d,0,s.width))*map.duration;
      }
    }
    return map.duration;
  }
  function firstFrameAt(time,fps){
    if(!Number.isFinite(time)||time<0||!Number.isFinite(fps)||fps<=0)throw Error('Invalid frame time.');
    return 1+Math.ceil(time*fps-1e-9);
  }
  return {make,sourceAt,speedAt,outputAt,firstFrameAt};
});
