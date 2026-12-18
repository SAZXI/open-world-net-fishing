(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.DoubleSupport=api;
})(globalThis,function(){
  const add=(a,b)=>a.map((v,i)=>v+b[i]),sub=(a,b)=>a.map((v,i)=>v-b[i]);
  const scale=(a,k)=>a.map(v=>v*k),dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0);
  const norm=a=>Math.hypot(...a),eps=1e-9;
  function projectBall(p,c,r){
    const d=sub(p,c),n=norm(d);return n<=r?p.slice():add(c,scale(d,r/n));
  }
  function perpendicular(u){
    const i=u.map(Math.abs).indexOf(Math.min(...u.map(Math.abs)));
    const e=[0,0,0];e[i]=1;const p=sub(e,scale(u,dot(e,u)));
    return scale(p,1/norm(p));
  }
  // Centers are ankle targets minus fixed hip offsets. Radii are maximum leg reaches.
  function project(p,centers,radii,allowStretch=false){
    if(p.length!==3||centers.length!==2||centers.some(c=>c.length!==3)||
      ![...p,...centers.flat(),...radii].every(Number.isFinite)||radii.length!==2||radii.some(r=>r<=0))
      throw Error('Invalid two-contact problem');
    const [a,b]=centers,dv=sub(b,a),d=norm(dv),gap=Math.max(0,d-radii[0]-radii[1]);
    const minimumStretch=gap/2;
    if(gap>eps&&!allowStretch)return {feasible:false,minimumStretch,position:null};
    const stretch=gap>0?minimumStretch:0,r=radii.map(x=>x+stretch);
    const result=(position,active)=>({feasible:gap<=eps,minimumStretch,stretch,position,active});
    const inside=(q,i)=>norm(sub(q,centers[i]))<=r[i]+eps;
    if(inside(p,0)&&inside(p,1))return result(p.slice(),'none');
    for(let i=0;i<2;i++){
      const q=projectBall(p,centers[i],r[i]);
      if(inside(q,1-i))return result(q,'sphere '+i);
    }
    // Neither single-ball projection is feasible, so both boundaries are active.
    if(d<eps)throw Error('Unexpected concentric intersection');
    const u=scale(dv,1/d),along=(r[0]**2-r[1]**2+d*d)/(2*d);
    const center=add(a,scale(u,along)),radius=Math.sqrt(Math.max(0,r[0]**2-along**2));
    const v=sub(sub(p,center),scale(u,dot(sub(p,center),u)));
    const n=norm(v),dir=n>eps?scale(v,1/n):perpendicular(u);
    return result(add(center,scale(dir,radius)),'both spheres');
  }
  function sequential(p,centers,radii,order=[0,1]){
    return order.reduce((q,i)=>projectBall(q,centers[i],radii[i]),p.slice());
  }
  function example(t,separation){
    const feet=[[-separation/2,.07,0],[separation/2,.07,0]];
    const offsets=[[-.12,0,0],[.12,0,0]];
    const centers=feet.map((f,i)=>sub(f,offsets[i]));
    const desired=[.28*Math.sin(2*Math.PI*t),.90+.09*Math.cos(2*Math.PI*t),0];
    return {feet,offsets,centers,radii:[.94,.78],desired};
  }
  return {add,sub,scale,dot,norm,projectBall,project,sequential,example};
});
