(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.ActingChoices=api;
})(globalThis,function(){
  'use strict';
  // Columns are time, pelvis x/y, torso lean, head lean, gaze angle, wrist x/y, net angle.
  const eager=[
    [0,0,.87,0,0,-18,.24,1.12,65],
    [.22,.01,.87,3,7,8,.26,1.15,68],
    [.52,.06,.88,12,15,8,.39,1.24,72],
    [.90,.10,.87,16,18,7,.53,1.30,76],
    [1.30,.12,.87,19,20,6,.65,1.33,79],
    [1.65,.13,.86,20,22,5,.76,1.34,80],
    [2,.12,.86,18,19,5,.82,1.32,80],
    [2.22,.13,.86,20,20,4,.85,1.31,80],
    [2.60,.05,.87,7,12,4,.53,1.18,75],
    [3.12,0,.87,0,4,4,.24,1.12,65],
    [3.5,0,.87,0,4,4,.24,1.12,65]
  ];
  const reluctant=[
    [0,0,.87,0,0,-18,.24,1.12,65],
    [.22,-.025,.86,-5,-9,-60,.22,1.10,60],
    [.52,-.055,.85,-10,-18,-105,.18,1.08,52],
    [.90,-.065,.85,-12,-20,-85,.20,1.10,55],
    [1.30,-.02,.86,-4,2,5,.40,1.20,65],
    [1.65,.07,.87,12,14,5,.68,1.29,77],
    [2,.12,.86,18,19,5,.82,1.32,80],
    [2.22,.07,.86,8,-3,-20,.73,1.23,75],
    [2.60,-.02,.86,-6,-16,-65,.36,1.10,65],
    [3.12,0,.87,0,-4,-20,.24,1.12,65],
    [3.5,0,.87,0,-4,-20,.24,1.12,65]
  ];
  const variants={eager,reluctant},duration=3.5,release=2;
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x)),rad=d=>d*Math.PI/180;
  const add=(a,b)=>[a[0]+b[0],a[1]+b[1]],sub=(a,b)=>[a[0]-b[0],a[1]-b[1]];
  const scale=(a,s)=>[a[0]*s,a[1]*s],dot=(a,b)=>a[0]*b[0]+a[1]*b[1],norm=a=>Math.hypot(...a);
  function slope(rows,i,k){
    if(i===0||i===rows.length-1)return 0;
    if(rows[i][0]===release&&k>=6)return 0;
    const a=(rows[i][k]-rows[i-1][k])/(rows[i][0]-rows[i-1][0]);
    const b=(rows[i+1][k]-rows[i][k])/(rows[i+1][0]-rows[i][0]);
    if(a*b<=0)return 0;
    return 2*a*b/(a+b);
  }
  function interpolate(rows,time){
    const t=clamp(time,rows[0][0],rows.at(-1)[0]);
    let i=0;while(i<rows.length-2&&t>rows[i+1][0])i++;
    const a=rows[i],b=rows[i+1],dt=b[0]-a[0],u=(t-a[0])/dt,u2=u*u,u3=u2*u;
    return a.slice(1).map((v,j)=>{
      const k=j+1;
      return (2*u3-3*u2+1)*v+(u3-2*u2+u)*dt*slope(rows,i,k)+
        (-2*u3+3*u2)*b[k]+(u3-u2)*dt*slope(rows,i+1,k);
    });
  }
  function solve(a,target,upper,lower,sign){
    const d=sub(target,a),len=norm(d),u=len>1e-10?scale(d,1/len):[0,-1];
    const reach=clamp(len,Math.abs(upper-lower)+1e-8,upper+lower-1e-8);
    const along=(upper*upper-lower*lower+reach*reach)/(2*reach);
    const bend=Math.sqrt(Math.max(0,upper*upper-along*along));
    const perp=[-u[1]*sign,u[0]*sign];
    const joint=add(a,add(scale(u,along),scale(perp,bend))),end=add(a,scale(u,reach));
    return {joint,end,error:norm(sub(end,target)),reachable:Math.abs(reach-len)<1e-6};
  }
  function sample(variant,time){
    if(!variants[variant]||!Number.isFinite(time))throw Error('Invalid acting sample');
    const t=clamp(time,0,duration);
    const [x,y,lean,headLean,gaze,wx,wy,netAngle]=interpolate(variants[variant],t);
    const hip=[x,y],shoulder=add(hip,[.48*Math.sin(rad(lean)),.48*Math.cos(rad(lean))]);
    const head=add(shoulder,[.16*Math.sin(rad(headLean)),.16*Math.cos(rad(headLean))]);
    const arm=solve(shoulder,[wx,wy],.38,.34,-1);
    const guard=variant==='reluctant'?clamp((-gaze-20)/85,0,1):0;
    const off=solve(shoulder,add(shoulder,[-.10+.25*guard-.3*x,-.52+.24*guard]),.38,.34,1);
    const feet=[[-.18,.10],[.20,.10]];
    const legs=feet.map(f=>({hip,knee:solve(hip,f,.46,.45,1).joint,foot:f}));
    const released=t>=release;
    const net=released?{position:[.82,1.32],angle:rad(80)}:{position:arm.end,angle:rad(netAngle)};
    const beat=t<.22?'Notice':t<.9?'Decide':t<1.65?'Offer':t<release?'Transfer':t<2.6?'Release':'Recover';
    return {time:t,hip,shoulder,head,lean:rad(lean),headLean:rad(headLean),gaze:rad(gaze),
      arm:{start:shoulder,elbow:arm.joint,hand:arm.end,error:arm.error,reachable:arm.reachable},
      offArm:{start:shoulder,elbow:off.joint,hand:off.end},legs,net,released,beat};
  }
  return {variants,duration,release,interpolate,solve,sample};
});
