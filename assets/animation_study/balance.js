(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.BalanceStudy=api;
})(globalThis,function(){
  'use strict';
  const add=(a,b)=>a.map((v,i)=>v+b[i]);
  const sub=(a,b)=>a.map((v,i)=>v-b[i]);
  const scale=(a,s)=>a.map(v=>v*s);
  const cross=(a,b)=>a[0]*b[1]-a[1]*b[0];
  function hull(points){
    const p=points.map(v=>v.slice()).sort((a,b)=>a[0]-b[0]||a[1]-b[1]);
    const half=pts=>{const out=[];for(const v of pts){while(out.length>=2&&cross(sub(out.at(-1),out.at(-2)),sub(v,out.at(-1)))<=0)out.pop();out.push(v)}return out};
    if(p.length<3)return p;
    return [...half(p).slice(0,-1),...half(p.slice().reverse()).slice(0,-1)];
  }
  function margin(point,polygon){
    if(polygon.length<3)throw Error('A support polygon needs area');
    return Math.min(...polygon.map((a,i)=>{
      const e=sub(polygon[(i+1)%polygon.length],a);return cross(e,sub(point,a))/Math.hypot(...e);
    }));
  }
  function foot(center,halfLength,halfWidth){
    if(!(halfLength>0&&halfWidth>0))throw Error('Invalid foot dimensions');
    return [-1,1].flatMap(x=>[-1,1].map(y=>[center[0]+x*halfLength,center[1]+y*halfWidth]));
  }
  function frequency(height,gravity=9.81){
    if(!(height>0&&gravity>0))throw Error('Positive height and gravity required');
    return Math.sqrt(gravity/height);
  }
  function capture(state,height,gravity=9.81){
    return add(state.p,scale(state.v,1/frequency(height,gravity)));
  }
  function advance(state,pressure,dt,height,gravity=9.81){
    if(!(dt>=0))throw Error('Invalid duration');
    const w=frequency(height,gravity), c=Math.cosh(w*dt), s=Math.sinh(w*dt), d=sub(state.p,pressure);
    return {p:add(pressure,add(scale(d,c),scale(state.v,s/w))),v:add(scale(d,w*s),scale(state.v,c))};
  }
  return {add,sub,scale,hull,margin,foot,frequency,capture,advance};
});
