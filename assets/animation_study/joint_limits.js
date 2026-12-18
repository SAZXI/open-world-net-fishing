(function(root,factory){
  const api=factory(typeof module==='object'&&module.exports?require('./pose_layers'):root.PoseLayers,
    typeof module==='object'&&module.exports?require('./motion_math'):root.MotionMath);
  if(typeof module==='object'&&module.exports)module.exports=api;else root.JointLimits=api;
})(globalThis,function(P,M){
  'use strict';
  const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0);
  const wrap=a=>Math.atan2(Math.sin(a),Math.cos(a));
  function unitAxis(axis){
    const n=Math.hypot(...axis);
    if(axis.length!==3||!Number.isFinite(n)||n===0)throw Error('Invalid twist axis');
    return axis.map(v=>v/n);
  }
  function decompose(rotation,axis,previousTwist=P.identity){
    const q=M.quatNormalize(rotation), a=unitAxis(axis), projection=dot(q.slice(0,3),a);
    const norm=Math.hypot(projection,q[3]), singular=norm<1e-8;
    const fallback=()=>{
      const old=M.quatNormalize(previousTwist), p=dot(old.slice(0,3),a);
      return Math.hypot(p,old[3])<1e-8?P.identity:M.quatNormalize([...a.map(v=>v*p),old[3]]);
    };
    const twist=singular?fallback():M.quatNormalize([...a.map(v=>v*projection),q[3]]);
    const swing=P.multiply(q,P.inverse(twist));
    return {swing,twist,singular};
  }
  function limit(rotation,axis,maxSwing,minTwist,maxTwist,previousTwist=P.identity){
    if(!(maxSwing>=0&&maxSwing<=Math.PI&&minTwist>=-Math.PI&&maxTwist<=Math.PI&&minTwist<=maxTwist))throw Error('Invalid joint limits');
    const a=unitAxis(axis), parts=decompose(rotation,a,previousTwist);
    const swing=parts.swing[3]<0?parts.swing.map(v=>-v):parts.swing;
    const swingAngle=2*Math.acos(M.clamp(swing[3],-1,1));
    const twistAngle=wrap(2*Math.atan2(dot(parts.twist.slice(0,3),a),parts.twist[3]));
    const s=swingAngle>maxSwing?M.quatSlerp(P.identity,swing,maxSwing/swingAngle):swing;
    const t=P.axis(a,M.clamp(twistAngle,minTwist,maxTwist));
    return {rotation:P.multiply(s,t),singular:parts.singular,swingAngle,twistAngle};
  }
  function limitLocal(local,rest,axis,maxSwing,minTwist,maxTwist,previousTwist=P.identity){
    const relative=P.multiply(P.inverse(rest),local);
    const result=limit(relative,axis,maxSwing,minTwist,maxTwist,previousTwist);
    return {...result,rotation:P.multiply(rest,result.rotation)};
  }
  return {decompose,limit,limitLocal,wrap};
});
