(function(root,factory){
  const api=factory(typeof module==='object'&&module.exports?require('./blend_space.js'):root.BlendSpace);
  if(typeof module==='object'&&module.exports)module.exports=api;else root.BlendContact=api;
})(globalThis,function(B){
  'use strict';
  const add=(a,b)=>a.map((v,i)=>v+b[i]),sub=(a,b)=>a.map((v,i)=>v-b[i]),scale=(a,k)=>a.map(v=>v*k);
  const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0),norm=a=>Math.hypot(...a);
  const unit=a=>scale(a,1/norm(a)),clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
  const smooth=x=>x*x*(3-2*x),mix=(a,b,t)=>add(a,scale(sub(b,a),t));
  function deck(t,moving){
    return moving?{position:[.4*Math.sin(1.3*t),.08*Math.sin(1.7*t),.22*Math.cos(1.1*t)],
      yaw:.16*Math.sin(1.4*t)}:{position:[0,0,0],yaw:0};
  }
  function rotate(p,yaw){
    const c=Math.cos(yaw),s=Math.sin(yaw);
    return [c*p[0]+s*p[2],p[1],-s*p[0]+c*p[2]];
  }
  const world=(p,d)=>add(rotate(p,d.yaw),d.position);
  const local=(p,d)=>rotate(sub(p,d.position),-d.yaw);
  function solveLeg(hip,target,kneeHint,upper=.48,lower=.48){
    const delta=sub(target,hip),distance=norm(delta);
    const u=distance>1e-10?scale(delta,1/distance):[0,-1,0];
    const reach=clamp(distance,Math.abs(upper-lower)+1e-7,upper+lower-1e-7);
    let pole=sub(sub(kneeHint,hip),scale(u,dot(sub(kneeHint,hip),u)));
    if(norm(pole)<1e-8){
      const fallback=Math.abs(u[2])<.9?[0,0,1]:[1,0,0];
      pole=sub(fallback,scale(u,dot(fallback,u)));
    }
    const along=(upper*upper-lower*lower+reach*reach)/(2*reach);
    const knee=add(hip,add(scale(u,along),scale(unit(pole),Math.sqrt(Math.max(0,upper*upper-along*along)))));
    const foot=add(hip,scale(u,reach));
    return {hip,knee,foot,error:norm(sub(foot,target)),reachable:Math.abs(reach-distance)<1e-6};
  }
  function create(options={}){
    const o={enter:.8,exit:.55,blendTime:.1,space:'support',...options};
    if(!(o.enter>o.exit&&o.enter<=1&&o.exit>=0&&o.blendTime>0)||!['support','world'].includes(o.space))
      throw Error('Invalid contact settings');
    const states=[0,1].map(()=>({locked:false,weight:0,anchor:null}));
    function update(pose,platform,dt){
      if(!Number.isFinite(dt)||dt<=0)throw Error('Invalid time step');
      const legs=pose.legs.map((leg,i)=>{
        const state=states[i],raw={hip:world(add(leg.hip,pose.root),platform),
          knee:world(add(leg.knee,pose.root),platform),foot:world(add(leg.foot,pose.root),platform)};
        if(!state.locked&&leg.contact>=o.enter){
          state.locked=true;
          if(!state.anchor){
            const anchor=local(raw.foot,platform);anchor[1]=.035;
            state.anchor=o.space==='support'?anchor:world(anchor,platform);
          }
        }else if(state.locked&&leg.contact<=o.exit)state.locked=false;
        state.weight=clamp(state.weight+(state.locked?1:-1)*dt/o.blendTime,0,1);
        const weight=smooth(state.weight);
        const anchor=state.anchor?(o.space==='support'?world(state.anchor,platform):state.anchor):raw.foot;
        const target=mix(raw.foot,anchor,weight);
        const corrected=solveLeg(raw.hip,target,raw.knee);
        if(!state.locked&&state.weight===0)state.anchor=null;
        return {raw,corrected,weight,locked:state.locked,contact:leg.contact,
          anchor:state.anchor?anchor:null,target};
      });
      return legs;
    }
    return {update};
  }
  function bake(velocity=[.4,1],options={}){
    const fps=120,seconds=options.seconds??6,solver=create(options),frames=[];
    for(let i=0;i<=Math.round(seconds*fps);i++){
      const t=i/fps,platform=deck(t,!!options.moving);
      const pose=B.sample(velocity,t,true,{matchStride:!!options.matchStride});
      const legs=solver.update(pose,platform,1/fps);
      frames.push({time:t,platform,root:pose.root,legs});
    }
    return frames;
  }
  function slip(frames,i,side,kind,fps=120){
    if(i<1)return 0;
    const a=frames[i-1],b=frames[i],foot=f=>local(f.legs[side][kind].foot,f.platform);
    return norm(sub(foot(b),foot(a)))*fps;
  }
  return {deck,world,local,solveLeg,create,bake,slip};
});
