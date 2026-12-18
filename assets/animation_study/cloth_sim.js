(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;else root.ClothStudy=api;
})(globalThis,function(){
  function triangleDistance(p,a,b,c){
    const sub=(u,v)=>u.map((x,i)=>x-v[i]),dot=(u,v)=>u.reduce((s,x,i)=>s+x*v[i],0);
    const ab=sub(b,a),ac=sub(c,a),ap=sub(p,a);
    const aa=dot(ab,ab),bb=dot(ab,ac),cc=dot(ac,ac),d=dot(ap,ab),e=dot(ap,ac),den=aa*cc-bb*bb;
    if(den>1e-12){
      const u=(cc*d-bb*e)/den,v=(aa*e-bb*d)/den;
      if(u>=0&&v>=0&&u+v<=1)return Math.hypot(...p.map((x,i)=>x-(a[i]+u*ab[i]+v*ac[i])));
    }
    function segment(x,y){
      const v=sub(y,x),w=sub(p,x),n=dot(v,v),t=n?Math.max(0,Math.min(1,dot(w,v)/n)):0;
      return Math.hypot(...w.map((q,i)=>q-t*v[i]));
    }
    return Math.min(segment(a,b),segment(b,c),segment(c,a));
  }
  // Position-based cloth. Coordinates are x across, y up, z depth.
  function create(options={}){
    const nx=options.nx||13,ny=options.ny||9,dt=options.dt||1/120;
    const iterations=options.iterations||8,wind=options.wind??3,collision=options.collision!==false;
    if(nx<3||ny<3||dt<=0||iterations<1)throw new Error('Invalid cloth settings');
    const width=2.2,height=1.4,spacingX=width/(nx-1),spacingY=height/(ny-1);
    const p=[],prev=[],rest=[],mass=[],edges=[];
    const id=(x,y)=>y*nx+x;
    for(let y=0;y<ny;y++)for(let x=0;x<nx;x++){
      const q=[x*spacingX,-y*spacingY,0];
      p.push(q.slice());prev.push(q.slice());rest.push(q);mass.push(x===0?0:1);
    }
    function edge(a,b,stiffness){
      const length=Math.hypot(...rest[a].map((v,j)=>v-rest[b][j]));
      edges.push({a,b,length,k:1-Math.pow(1-stiffness,1/iterations)});
    }
    for(let y=0;y<ny;y++)for(let x=0;x<nx;x++){
      if(x+1<nx)edge(id(x,y),id(x+1,y),1);
      if(y+1<ny)edge(id(x,y),id(x,y+1),1);
      if(x+1<nx&&y+1<ny){
        edge(id(x,y),id(x+1,y+1),.85);edge(id(x+1,y),id(x,y+1),.85);
      }
      if(x+2<nx)edge(id(x,y),id(x+2,y),.25);
      if(y+2<ny)edge(id(x,y),id(x,y+2),.25);
    }
    const sphere={center:[1.2,-.72,.38],radius:.32};
    let time=0;
    function step(){
      time+=dt;
      for(let i=0;i<p.length;i++){
        if(!mass[i])continue;
        const q=p[i],old=prev[i],v=q.map((x,j)=>(x-old[j])*Math.exp(-.7*dt));
        const force=[12,-9.81,wind*(1+.38*Math.sin(5*time-3*q[0]+q[1]))];
        for(let j=0;j<3;j++){old[j]=q[j];q[j]+=v[j]+force[j]*dt*dt}
      }
      for(let iter=0;iter<iterations;iter++){
        for(const e of edges){
          const a=p[e.a],b=p[e.b],wa=mass[e.a],wb=mass[e.b],w=wa+wb;
          if(!w)continue;
          const d=b.map((v,j)=>v-a[j]),len=Math.hypot(...d);
          if(len<1e-9)continue;
          const f=e.k*(len-e.length)/(len*w);
          for(let j=0;j<3;j++){a[j]+=d[j]*f*wa;b[j]-=d[j]*f*wb}
        }
        for(let i=0;i<p.length;i++){
          if(!mass[i])continue;
          const q=p[i];
          if(collision){
            const d=q.map((v,j)=>v-sphere.center[j]),len=Math.hypot(...d);
            const clearance=sphere.radius+.035;
            if(len<clearance){
              const normal=len>1e-9?d.map(v=>v/len):[0,0,1];
              for(let j=0;j<3;j++)q[j]=sphere.center[j]+normal[j]*clearance;
            }
          }
          q[1]=Math.max(-2.25,q[1]);
        }
      }
    }
    function snapshot(){return p.map(q=>q.slice())}
    function diagnostics(){
      let stretch=0,penetration=0,surfacePenetration=0,pinError=0,contacts=0;
      for(const e of edges)if(e.length>0){
        const d=Math.hypot(...p[e.a].map((v,j)=>v-p[e.b][j]));
        stretch=Math.max(stretch,Math.abs(d/e.length-1));
      }
      for(let i=0;i<p.length;i++){
        if(!mass[i])pinError=Math.max(pinError,Math.hypot(...p[i].map((v,j)=>v-rest[i][j])));
        const distance=Math.hypot(...p[i].map((v,j)=>v-sphere.center[j]));
        penetration=Math.max(penetration,sphere.radius-distance);
        if(Math.abs(distance-(sphere.radius+.035))<1e-4)contacts++;
      }
      for(let y=0;y<ny-1;y++)for(let x=0;x<nx-1;x++){
        const a=id(x,y),b=id(x+1,y),c=id(x+1,y+1),d=id(x,y+1);
        for(const tri of [[a,b,c],[a,c,d],[a,b,d],[b,c,d]]){
          surfacePenetration=Math.max(surfacePenetration,sphere.radius-triangleDistance(sphere.center,...tri.map(i=>p[i])));
        }
      }
      return {stretch,penetration,surfacePenetration,pinError,contacts};
    }
    return {nx,ny,dt,sphere,step,snapshot,diagnostics};
  }
  function bake(options={},seconds=3,fps=30){
    const sim=create(options),substeps=Math.round(1/(sim.dt*fps));
    if(substeps<1||Math.abs(substeps*sim.dt*fps-1)>1e-8)throw new Error('Frame rate must divide step rate');
    const frames=[sim.snapshot()],stats=[sim.diagnostics()];
    for(let f=0;f<Math.round(seconds*fps);f++){
      for(let s=0;s<substeps;s++)sim.step();
      frames.push(sim.snapshot());stats.push(sim.diagnostics());
    }
    return {nx:sim.nx,ny:sim.ny,sphere:sim.sphere,frames,stats,fps,collision:options.collision!==false};
  }
  return {create,bake,triangleDistance};
});
