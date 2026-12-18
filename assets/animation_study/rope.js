(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.RopeStudy=api;
})(globalThis,function(){
  'use strict';
  const defaults={segments:24,length:4,massPerMeter:.08,stiffness:5000,substeps:4,iterations:12,
    gravity:9.81,damping:1.2,wind:0,obstacle:true,radius:.025};
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
  function anchors(t){
    return [[0,2.2],[2.8+.65*Math.sin(2*Math.PI*t/3),2.2+.35*Math.sin(Math.PI*t)]];
  }
  const obstacle={x:1.9,y:.55,radius:.38};
  function create(options={}){
    const o={...defaults,...options};
    for(const k of ['segments','substeps','iterations'])if(!Number.isInteger(o[k])||o[k]<1)throw Error('Invalid '+k);
    for(const k of ['length','massPerMeter','stiffness','radius'])if(!Number.isFinite(o[k])||o[k]<=0)throw Error('Invalid '+k);
    for(const k of ['gravity','damping','wind'])if(!Number.isFinite(o[k]))throw Error('Invalid '+k);
    if(o.damping<0||o.gravity<0)throw Error('Invalid force settings');
    const [a,b]=anchors(0),n=o.segments,rest=o.length/n;
    if(Math.hypot(b[0]-a[0],b[1]-a[1])>o.length)throw Error('Rope shorter than anchor distance');
    function initial(sag){
      return Array.from({length:n*32+1},(_,i)=>{
        const u=i/(n*32);return [a[0]+u*(b[0]-a[0]),a[1]+u*(b[1]-a[1])-sag*Math.sin(Math.PI*u)];
      });
    }
    function length(p){return p.slice(1).reduce((sum,v,i)=>sum+Math.hypot(v[0]-p[i][0],v[1]-p[i][1]),0)}
    let lo=0,hi=o.length;
    for(let i=0;i<45;i++){const mid=(lo+hi)/2;if(length(initial(mid))<o.length)lo=mid;else hi=mid;}
    const curve=initial((lo+hi)/2),arc=[0];
    for(let i=1;i<curve.length;i++)arc.push(arc[i-1]+Math.hypot(curve[i][0]-curve[i-1][0],curve[i][1]-curve[i-1][1]));
    let j=1;
    const p=Array.from({length:n+1},(_,i)=>{
      const d=arc.at(-1)*i/n;
      while(j<arc.length-1&&arc[j]<d)j++;
      const t=(d-arc[j-1])/(arc[j]-arc[j-1]);
      return curve[j-1].map((x,k)=>x+t*(curve[j][k]-x));
    });
    const v=p.map(()=>[0,0]),tension=Array(n).fill(0);
    const invMass=1/(o.massPerMeter*rest);
    const w=i=>i===0||i===n?0:invMass;
    let time=0;
    function step(dt){
      if(!Number.isFinite(dt)||dt<=0)throw Error('Invalid time step');
      const h=dt/o.substeps;
      for(let sub=0;sub<o.substeps;sub++){
        time+=h;
        const old=p.map(x=>x.slice()),pins=anchors(time),lambda=Array(n).fill(0);
        for(let i=1;i<n;i++){
          v[i][0]=(v[i][0]+o.wind*Math.sin(2*time+i*.15)*h)*Math.exp(-o.damping*h);
          v[i][1]=(v[i][1]-o.gravity*h)*Math.exp(-o.damping*h);
          p[i][0]+=v[i][0]*h;p[i][1]+=v[i][1]*h;
        }
        p[0]=pins[0];p[n]=pins[1];
        // Compliance for each axial segment is length / axial rigidity.
        const alpha=(rest/o.stiffness)/(h*h);
        for(let iter=0;iter<o.iterations;iter++){
          for(let k=0;k<n;k++){
            const i=iter%2===0?k:n-1-k,j=i+1;
            const dx=p[j][0]-p[i][0],dy=p[j][1]-p[i][1],d=Math.hypot(dx,dy);
            if(d<1e-12)continue;
            const nx=dx/d,ny=dy/d,dl=(-(d-rest)-alpha*lambda[i])/(w(i)+w(j)+alpha);
            lambda[i]+=dl;
            p[i][0]-=w(i)*nx*dl;p[i][1]-=w(i)*ny*dl;
            p[j][0]+=w(j)*nx*dl;p[j][1]+=w(j)*ny*dl;
          }
          for(let i=1;i<n;i++){
            p[i][1]=Math.max(o.radius,p[i][1]);
            if(o.obstacle){
              const dx=p[i][0]-obstacle.x,dy=p[i][1]-obstacle.y,d=Math.hypot(dx,dy),r=obstacle.radius+o.radius;
              if(d<r){p[i][0]=obstacle.x+(d>1e-12?dx/d:0)*r;p[i][1]=obstacle.y+(d>1e-12?dy/d:1)*r;}
            }
          }
        }
        for(let i=1;i<n;i++){v[i][0]=(p[i][0]-old[i][0])/h;v[i][1]=(p[i][1]-old[i][1])/h;}
        for(let i=0;i<n;i++)tension[i]=Math.max(0,-lambda[i]/(h*h));
      }
      return snapshot();
    }
    function snapshot(){
      const lengths=p.slice(1).map((q,i)=>Math.hypot(q[0]-p[i][0],q[1]-p[i][1]));
      return {time,points:p.map(q=>q.slice()),tension:tension.slice(),length:lengths.reduce((a,b)=>a+b,0),
        maxStretch:Math.max(...lengths.map(x=>Math.max(0,x/rest-1)))};
    }
    return {step,snapshot,options:o};
  }
  function bake(options={},fps=60,seconds=6){
    const sim=create(options),frames=[sim.snapshot()];
    for(let i=0;i<Math.round(fps*seconds);i++)frames.push(sim.step(1/fps));
    return frames;
  }
  return {defaults,anchors,obstacle,create,bake};
});
