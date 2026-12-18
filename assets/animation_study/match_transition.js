(function(root,factory){
  const common=typeof module==='object'&&module.exports;
  const api=factory(common?require('./motion_matching.js'):root.MotionMatching,
    common?require('./inertial_transition.js'):root.InertialTransition,
    common?require('./blend_contact.js'):root.BlendContact);
  if(common)module.exports=api;else root.MatchTransition=api;
})(globalThis,function(M,I,C){
  'use strict';
  const add=(a,b)=>a.map((x,i)=>x+b[i]),sub=(a,b)=>a.map((x,i)=>x-b[i]);
  const scale=(a,k)=>a.map(x=>x*k),norm=a=>Math.hypot(...a);
  const smooth=x=>{x=Math.max(0,Math.min(1,x));return x*x*(3-2*x);};
  function support(t,moving){
    return moving?{x:.3*Math.sin(2*t),v:.6*Math.cos(2*t)}:{x:0,v:0};
  }
  function old(moving){
    const s=support(0,moving);
    return {root:{p:[0,.83,0],v:[1.4+s.v,0,0]},feet:[
      {p:[.12,.07,.12],v:[s.v,0,0]},
      {p:[-.22,.20,-.12],v:[1.3+s.v,.15,0]}
    ]};
  }
  function incoming(t,moving){
    const c=M.clips[2],s=support(t,moving),root={p:[c.speed*t+s.x,.83,0],v:[c.speed+s.v,0,0]};
    const feet=M.feet(c,.22+t*c.frequency).map((f,i)=>({
      p:[root.p[0]+f.position[0],.07+f.position[2],i?-.12:.12],
      v:[root.v[0]+f.velocity[0],f.velocity[2],0]
    }));
    return {root,feet};
  }
  function correct(a,b0,b,t,rate){
    const d=sub(a.p,b0.p),v=sub(a.v,b0.v);
    const offset=d.map((x,i)=>I.decay(x,v[i],rate,t));
    return {p:add(b.p,offset.map(o=>o.x)),v:add(b.v,offset.map(o=>o.v))};
  }
  function sample(t,mode='contact',options={}){
    const {rate=10,moving=false,hold=.28,release=.14}=options;
    if(!Number.isFinite(t)||t<0||!['hard','inertial','contact'].includes(mode)||
      !(rate>0&&hold>=0&&release>0))throw Error('Invalid transition');
    const a=old(moving),b=incoming(t,moving),b0=incoming(0,moving);
    let root=mode==='hard'?b.root:correct(a.root,b0.root,b.root,t,rate);
    const targets=b.feet.map((f,i)=>{
      let target=mode==='hard'?f:correct(a.feet[i],b0.feet[i],f,t,rate);
      const s=support(t,moving),anchor=add(a.feet[0].p,[s.x,0,0]);
      const lock=mode==='contact'&&i===0?1-smooth((t-hold)/release):0;
      const u=Math.max(0,Math.min(1,(t-hold)/release));
      const dl=mode==='contact'&&i===0?-6*u*(1-u)/release:0;
      const p=add(scale(target.p,1-lock),scale(anchor,lock));
      const v=add(add(scale(target.v,1-lock),scale([s.v,0,0],lock)),scale(sub(anchor,target.p),dl));
      return {p,v,raw:target.p,anchor,lock};
    });
    let pelvisCorrection=[0,0,0];
    if(mode==='contact'&&targets[0].lock>0){
      const foot=targets[0],hip=add(root.p,[0,0,.12]),d=sub(hip,foot.p),len=norm(d);
      const threshold=.91,band=.025,x=len-threshold;
      const amount=x<=-band?0:x>=band?x:(x+band)**2/(4*band);
      const slope=x<=-band?0:x>=band?1:(x+band)/(2*band);
      if(len>1e-10&&amount>0){
        const n=scale(d,1/len),dv=sub(root.v,foot.v);
        const speed=n.reduce((s,z,i)=>s+z*dv[i],0);
        const dn=scale(sub(dv,scale(n,speed)),1/len);
        const lock=foot.lock,u=Math.max(0,Math.min(1,(t-hold)/release));
        const dl=-6*u*(1-u)/release;
        pelvisCorrection=scale(n,-amount*lock);
        root={p:add(root.p,pelvisCorrection),
          v:sub(root.v,add(scale(dn,amount*lock),scale(n,slope*speed*lock+amount*dl)))};
      }
    }
    const feet=targets.map((target,i)=>{
      const hip=add(root.p,[0,0,i?-.12:.12]);
      const leg=C.solveLeg(hip,target.p,add(hip,[.35,-.4,0]));
      return {target:target.p,velocity:target.v,raw:target.raw,anchor:target.anchor,lock:target.lock,leg};
    });
    return {root,feet,pelvisCorrection};
  }
  return {support,old,incoming,correct,sample};
});
