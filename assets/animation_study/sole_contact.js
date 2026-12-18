(function(root,factory){
  const common=typeof module==='object'&&module.exports;
  const api=factory(common?require('./blend_space.js'):root.BlendSpace,common?require('./blend_contact.js'):root.BlendContact);
  if(common)module.exports=api;else root.SoleContact=api;
})(globalThis,function(B,C){
  'use strict';
  const heel=[0,-.07,-.10],toe=[0,-.07,.18],rad=d=>d*Math.PI/180;
  const add=(a,b)=>a.map((v,i)=>v+b[i]),sub=(a,b)=>a.map((v,i)=>v-b[i]);
  const mix=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*t);
  const smooth=t=>t*t*(3-2*t),clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
  function rotate(p,a){
    return [p[0],Math.cos(a)*p[1]-Math.sin(a)*p[2],Math.sin(a)*p[1]+Math.cos(a)*p[2]];
  }
  const point=(ankle,angle,p)=>add(ankle,rotate(p,angle));
  function clearFloor(ankle,angle){
    const low=Math.min(point(ankle,angle,heel)[1],point(ankle,angle,toe)[1]);
    return [ankle[0],ankle[1]-Math.min(0,low),ankle[2]];
  }
  function roll(phase,stance,idle=false){
    if(idle)return {angle:0,part:'flat',stance:true};
    const p=((phase%1)+1)%1;
    if(p<stance){
      const u=p/stance;
      if(u<.22)return {angle:rad(-20)*(1-smooth(u/.22)),part:'heel',stance:true};
      if(u<.70)return {angle:0,part:'flat',stance:true};
      return {angle:rad(35)*smooth((u-.70)/.30),part:'toe',stance:true};
    }
    const u=(p-stance)/(1-stance);
    return {angle:rad(35)+(rad(-20)-rad(35))*smooth(u),part:'swing',stance:false};
  }
  function bake(velocity=[.4,1],options={}){
    const fps=120,frames=[],blend=options.blendTime??.05;
    if(!(blend>0))throw Error('Invalid blend time');
    const states=[0,1].map(()=>({stance:false,weight:0,flat:null}));
    for(let frame=0;frame<=Math.round((options.seconds??6)*fps);frame++){
      const time=frame/fps,pose=B.sample(velocity,time,true,{matchStride:!!options.matchStride});
      const moving=1-pose.weights[0],idle=moving<1e-6;
      const stance=idle?.62:B.clips.reduce((s,c,i)=>s+(i?pose.weights[i]*c.stance:0),0)/moving;
      const platform=C.deck(time,!!options.moving);
      const legs=pose.legs.map((leg,i)=>{
        const state=states[i],r=roll(pose.phase+i*.5,stance,idle);
        const hip=add(leg.hip,pose.root),hint=add(leg.knee,pose.root);
        const raw=clearFloor(add(add(leg.foot,pose.root),[0,.035,0]),r.angle);
        if(r.stance&&!state.stance)state.flat=[raw[0],.07,raw[2]];
        state.stance=r.stance;
        state.weight=clamp(state.weight+(r.stance?1:-1)/(fps*blend),0,1);
        const weight=smooth(state.weight),flat=state.flat||[raw[0],.07,raw[2]];
        const pivot=r.part==='heel'||r.part==='flat'?heel:toe;
        const anchor=add(flat,pivot);
        let pivotTarget=sub(anchor,rotate(pivot,r.angle));
        pivotTarget=clearFloor(pivotTarget,r.angle);
        const ankle=C.solveLeg(hip,mix(raw,flat,weight),hint);
        const corrected=C.solveLeg(hip,mix(raw,pivotTarget,weight),hint);
        const rawLeg=C.solveLeg(hip,raw,hint);
        if(!r.stance&&state.weight===0)state.flat=null;
        return {raw:rawLeg,ankle,corrected,angle:r.angle,part:r.part,weight,anchor,stance:r.stance};
      });
      frames.push({time,platform,root:pose.root,legs});
    }
    return frames;
  }
  function solePoint(leg,kind,p){return point(leg[kind].foot,leg.angle,p);}
  return {heel,toe,rotate,point,clearFloor,roll,bake,solePoint};
});
