(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.BlendSpace=api;
})(globalThis,function(){
  'use strict';
  const clips=[
    {name:'Idle',v:[0,0],period:1,stance:1,offset:0,lift:0,height:.82,bob:0},
    {name:'Forward walk',v:[0,1],period:.8,stance:.62,offset:.23,lift:.12,height:.82,bob:.015},
    {name:'Forward run',v:[0,2],period:.56,stance:.32,offset:.43,lift:.23,height:.80,bob:.028},
    {name:'Right strafe',v:[1,0],period:.88,stance:.62,offset:.12,lift:.12,height:.82,bob:.015},
    {name:'Backward',v:[0,-1],period:.94,stance:.62,offset:.61,lift:.11,height:.82,bob:.015},
    {name:'Left strafe',v:[-1,0],period:.88,stance:.62,offset:.35,lift:.12,height:.82,bob:.015}
  ];
  const triangles=[[0,3,1],[1,3,2],[0,1,5],[1,2,5],[0,4,3],[0,5,4]];
  const hull=[2,3,4,5];
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x)),wrap=x=>((x%1)+1)%1;
  const add=(a,b)=>a.map((v,i)=>v+b[i]),sub=(a,b)=>a.map((v,i)=>v-b[i]),scale=(a,s)=>a.map(v=>v*s);
  const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0),norm=a=>Math.hypot(...a),unit=a=>scale(a,1/norm(a));
  function bary(p,a,b,c){
    const d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1]);
    const u=((b[1]-c[1])*(p[0]-c[0])+(c[0]-b[0])*(p[1]-c[1]))/d;
    const v=((c[1]-a[1])*(p[0]-c[0])+(a[0]-c[0])*(p[1]-c[1]))/d;
    return [u,v,1-u-v];
  }
  function weights(input){
    if(input.length!==2||!input.every(Number.isFinite))throw Error('Invalid velocity');
    let p=input.slice();
    function find(){
      for(const tri of triangles){
        const w=bary(p,...tri.map(i=>clips[i].v));
        if(w.every(x=>x>=-1e-9)){
          const out=clips.map(()=>0);tri.forEach((id,i)=>out[id]=Math.max(0,w[i]));
          const sum=out.reduce((a,b)=>a+b,0);
          return {velocity:p,weights:out.map(x=>x/sum)};
        }
      }
      return null;
    }
    let found=find();if(found)return found;
    let best=Infinity,nearest;
    for(let i=0;i<hull.length;i++){
      const a=clips[hull[i]].v,b=clips[hull[(i+1)%hull.length]].v,d=sub(b,a);
      const q=add(a,scale(d,clamp(dot(sub(p,a),d)/dot(d,d),0,1))),dist=norm(sub(p,q));
      if(dist<best){best=dist;nearest=q;}
    }
    p=nearest;return find();
  }
  const qnorm=q=>scale(q,1/norm(q)),inv=q=>[-q[0],-q[1],-q[2],q[3]];
  function mul(a,b){
    const [x,y,z,w]=a,[i,j,k,r]=b;
    return qnorm([w*i+x*r+y*k-z*j,w*j-x*k+y*r+z*i,w*k+x*j-y*i+z*r,w*r-x*i-y*j-z*k]);
  }
  function rotate(q,v){
    const [x,y,z,w]=q,[a,b,c]=v;
    const tx=2*(y*c-z*b),ty=2*(z*a-x*c),tz=2*(x*b-y*a);
    return [a+w*tx+y*tz-z*ty,b+w*ty+z*tx-x*tz,c+w*tz+x*ty-y*tx];
  }
  function fromDown(v){
    const a=[0,-1,0],b=unit(v),cross=[-b[2],0,b[0]];
    return qnorm([...cross,1+dot(a,b)]);
  }
  function blendQ(qs,ws){
    const ref=qs[ws.findIndex(w=>w>1e-9)],sum=[0,0,0,0];
    qs.forEach((q,i)=>{const sign=dot(q,ref)<0?-1:1;for(let k=0;k<4;k++)sum[k]+=ws[i]*sign*q[k]});
    return qnorm(sum);
  }
  function clipPose(clip,phase,strideScale=1){
    const speed=norm(clip.v),dir=speed?scale(clip.v,1/speed):[0,0];
    const height=clip.height+clip.bob*Math.cos(4*Math.PI*phase);
    const legs=[0,.5].map((offset,side)=>{
      const ph=wrap(phase+offset),stance=ph<clip.stance;
      const stride=speed*clip.period*strideScale,half=stride*clip.stance/2;
      let distance,lift=0;
      if(stance)distance=half-stride*ph;
      else{
        const u=(ph-clip.stance)/(1-clip.stance),u2=u*u,u3=u2*u;
        const m=-stride*(1-clip.stance);
        distance=(2*u3-3*u2+1)*(-half)+(u3-2*u2+u)*m+(-2*u3+3*u2)*half+(u3-u2)*m;
        lift=clip.lift*Math.sin(Math.PI*u)**2;
      }
      const hip=[side?.14:-.14,height,0];
      const target=[hip[0]+dir[0]*distance,.035+lift,dir[1]*distance];
      const d=sub(target,hip),len=norm(d),u=unit(d),a=.48,b=.48;
      const reach=clamp(len,1e-8,a+b-1e-8),along=(a*a-b*b+reach*reach)/(2*reach);
      const pole=[0,0,1],bend=unit(sub(pole,scale(u,dot(pole,u))));
      const knee=add(hip,add(scale(u,along),scale(bend,Math.sqrt(Math.max(0,a*a-along*along)))));
      const ankle=add(hip,scale(u,reach));
      const upper=fromDown(sub(knee,hip)),lower=fromDown(sub(ankle,knee));
      return {upper,lower:mul(inv(upper),lower),stance:speed===0||stance};
    });
    return {height,legs};
  }
  function sample(input,time,synchronized=true,options={}){
    const {velocity,weights:ws}=weights(input);
    const moving=ws.slice(1).reduce((a,b)=>a+b,0);
    const freq=moving>1e-9?clips.reduce((s,c,i)=>s+(i?ws[i]/c.period:0),0)/moving:1;
    const phase=wrap(time*freq+(options.phaseOffset||0));
    const poses=clips.map(c=>clipPose(c,synchronized?phase:wrap(time/c.period+c.offset),
      synchronized&&options.matchStride?1/(c.period*freq):1));
    const height=poses.reduce((s,p,i)=>s+p.height*ws[i],0);
    const legs=[0,1].map(side=>{
      const upper=blendQ(poses.map(p=>p.legs[side].upper),ws);
      const lower=blendQ(poses.map(p=>p.legs[side].lower),ws);
      const hip=[side?.14:-.14,height,0],knee=add(hip,rotate(upper,[0,-.48,0]));
      const foot=add(knee,rotate(mul(upper,lower),[0,-.48,0]));
      const contact=ws.reduce((s,w,i)=>s+(poses[i].legs[side].stance?w:0),0);
      return {hip,knee,foot,contact};
    });
    return {velocity,weights:ws,phase,frequency:freq,height,legs,root:[velocity[0]*time,0,velocity[1]*time]};
  }
  function footSpeed(input,time,sync,options={}){
    const dt=1e-4,a=sample(input,time-dt,sync,options),b=sample(input,time+dt,sync,options);
    return a.legs.map((leg,i)=>norm(scale(sub(add(b.legs[i].foot,b.root),add(leg.foot,a.root)),1/(2*dt))));
  }
  return {clips,triangles,hull,weights,clipPose,sample,footSpeed};
});
