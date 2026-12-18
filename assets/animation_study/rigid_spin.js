(function(root,factory){
  const api=factory(typeof module==='object'&&module.exports?require('./motion_math'):root.MotionMath);
  if(typeof module==='object'&&module.exports)module.exports=api;else root.RigidSpin=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(M){
  'use strict';
  const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
  const inertia=([x,y,z])=>[(y*y+z*z)/12,(x*x+z*z)/12,(x*x+y*y)/12];
  function derivative(s,I){
    const [x,y,z,w,a,b,c]=s;
    const momentum=[I[0]*a,I[1]*b,I[2]*c];
    const torque=cross(momentum,[a,b,c]);
    // qdot = 1/2 q * (omega, 0), with omega in body coordinates.
    return [(w*a+y*c-z*b)/2,(w*b+z*a-x*c)/2,(w*c+x*b-y*a)/2,(-x*a-y*b-z*c)/2,
      torque[0]/I[0],torque[1]/I[1],torque[2]/I[2]];
  }
  const add=(a,b,k)=>a.map((v,i)=>v+k*b[i]);
  function step(s,I,dt){
    const a=derivative(s,I),b=derivative(add(s,a,dt/2),I),c=derivative(add(s,b,dt/2),I),d=derivative(add(s,c,dt),I);
    const out=s.map((v,i)=>v+dt*(a[i]+2*b[i]+2*c[i]+d[i])/6);
    const q=M.quatNormalize(out.slice(0,4));return [...q,...out.slice(4)];
  }
  function invariants(s,I){
    const omega=s.slice(4),body=omega.map((v,i)=>v*I[i]);
    return {energy:omega.reduce((sum,v,i)=>sum+v*body[i]/2,0),momentum:M.quatRotate(s.slice(0,4),body)};
  }
  function simulate(omega,dimensions=[1.5,.85,.45],duration=6,hz=240){
    const I=inertia(dimensions), states=[[0,0,0,1,...omega]];
    for(let i=0;i<Math.round(duration*hz);i++)states.push(step(states[i],I,1/hz));
    return {I,states,hz,omega:omega.slice(),dimensions:dimensions.slice()};
  }
  function sample(sim,t){
    const f=Math.max(0,Math.min(sim.states.length-1,t*sim.hz)),i=Math.floor(f),u=f-i;
    const a=sim.states[i],b=sim.states[Math.min(i+1,sim.states.length-1)];
    return [...M.quatSlerp(a.slice(0,4),b.slice(0,4),u),...a.slice(4).map((v,k)=>v+(b[k+4]-v)*u)];
  }
  function constantSpin(omega,t){
    const n=Math.hypot(...omega);if(!n)return [0,0,0,1,0,0,0];
    const s=Math.sin(n*t/2)/n;return [...omega.map(v=>v*s),Math.cos(n*t/2),...omega];
  }
  return {inertia,step,invariants,simulate,sample,constantSpin};
});
