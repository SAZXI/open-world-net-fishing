// Shared by the browser lab and Node tests.
(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.MotionMath = api;
})(globalThis, function () {
  const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
  const mix = (a, b, t) => a + (b - a) * t;
  const ease = (t, mode) => {
    t = clamp(t, 0, 1);
    if (mode === 'linear') return t;
    if (mode === 'smooth') return t * t * (3 - 2 * t);
    if (mode === 'hold') return t < 1 ? 0 : 1;
    throw new Error('Unknown interpolation');
  };
  function twoBone(x, y, a, b, bend) {
    if (!(a > 0 && b > 0)) throw new Error('Positive lengths required');
    const d = Math.hypot(x, y);
    const c = clamp((d * d - a * a - b * b) / (2 * a * b), -1, 1);
    const elbow = (bend < 0 ? -1 : 1) * Math.acos(c);
    const shoulder = Math.atan2(y, x) - Math.atan2(b * Math.sin(elbow), a + b * Math.cos(elbow));
    const joint = [a * Math.cos(shoulder), a * Math.sin(shoulder)];
    const end = [joint[0] + b * Math.cos(shoulder + elbow), joint[1] + b * Math.sin(shoulder + elbow)];
    return { joint, end, shoulder, elbow, reachable: d >= Math.abs(a - b) && d <= a + b };
  }
  function wave(t, index, lag, amplitude) {
    return amplitude * Math.sin(2 * Math.PI * t - index * lag);
  }
  function bounce(t) {
    // Equal-height ballistic flights with a brief contact hold in each half cycle.
    const p = ((t * 2) % 1 + 1) % 1;
    const flight = clamp((p - 0.08) / 0.84, 0, 1);
    const height = 4 * flight * (1 - flight);
    const contact = 1 - Math.min(1, Math.min(flight, 1 - flight) / 0.12);
    return { height, squash: 1 - 0.35 * contact };
  }
  // Cubic Bezier timing curves map elapsed time (x) to progress (y).
  function bezierTime(t, x1, y1, x2, y2) {
    if (x1 < 0 || x1 > 1 || x2 < 0 || x2 > 1) throw new Error('Time handles must be in [0, 1]');
    t = clamp(t, 0, 1);
    if (t === 0 || t === 1) return t;
    const cubic = (u, a, b) => 3*(1-u)*(1-u)*u*a + 3*(1-u)*u*u*b + u*u*u;
    let lo=0, hi=1;
    for (let i=0; i<48; i++) {
      const mid=(lo+hi)/2;
      if (cubic(mid,x1,x2)<t) lo=mid; else hi=mid;
    }
    return cubic((lo+hi)/2,y1,y2);
  }
  // Exact displacement and velocity of m*x'' + c*x' + k*x = 0.
  function springExact(t, x, velocity, mass, stiffness, damping) {
    if (!(t>=0 && mass>0 && stiffness>0 && damping>=0)) throw new Error('Invalid spring parameters');
    const a=damping/(2*mass), w2=stiffness/mass, disc=a*a-w2;
    if (Math.abs(disc)<1e-10*w2) {
      const b=velocity+a*x, e=Math.exp(-a*t);
      return {x:e*(x+b*t), v:e*(b-a*(x+b*t))};
    }
    if (disc<0) {
      const w=Math.sqrt(-disc), b=(velocity+a*x)/w, co=Math.cos(w*t), si=Math.sin(w*t), e=Math.exp(-a*t);
      const p=x*co+b*si;
      return {x:e*p,v:e*(-a*p-x*w*si+b*w*co)};
    }
    const d=Math.sqrt(disc), r1=-w2/(a+d), r2=-a-d;
    const c1=(velocity-r2*x)/(r1-r2), c2=x-c1;
    return {x:c1*Math.exp(r1*t)+c2*Math.exp(r2*t),
      v:r1*c1*Math.exp(r1*t)+r2*c2*Math.exp(r2*t)};
  }
  function springStep(state, dt, mass, stiffness, damping, method) {
    if (!(dt>=0 && mass>0 && stiffness>0 && damping>=0)) throw new Error('Invalid spring parameters');
    const acc=(-stiffness*state.x-damping*state.v)/mass;
    const v=state.v+acc*dt;
    if (method==='explicit') return {x:state.x+state.v*dt,v};
    if (method==='semi') return {x:state.x+v*dt,v};
    throw new Error('Unknown integration method');
  }
  // Local joint angles are relative to their parent, in radians.
  function forwardChain(lengths, angles) {
    if (lengths.length!==angles.length || lengths.some(x=>!(x>0))) throw new Error('Invalid chain');
    const points=[[0,0]]; let angle=0, x=0, y=0;
    for(let i=0;i<lengths.length;i++){
      angle+=angles[i]; x+=lengths[i]*Math.cos(angle); y+=lengths[i]*Math.sin(angle);
      points.push([x,y]);
    }
    return points;
  }
  function retargetAngles(sourcePose, sourceRest, targetRest) {
    if(sourcePose.length!==sourceRest.length || sourcePose.length!==targetRest.length) throw new Error('Joint map mismatch');
    return sourcePose.map((v,i)=>targetRest[i]+Math.atan2(Math.sin(v-sourceRest[i]),Math.cos(v-sourceRest[i])));
  }
  function spriteFrame(time, durations) {
    if(!durations.length || durations.some(d=>!(d>0))) throw new Error('Positive frame durations required');
    const total=durations.reduce((a,b)=>a+b,0);
    let t=((time%total)+total)%total;
    for(let i=0;i<durations.length;i++){if(t<durations[i])return i;t-=durations[i]}
    return durations.length-1;
  }
  function quatNormalize(q) {
    const n=Math.hypot(...q);
    if(q.length!==4 || !(n>0)) throw new Error('Invalid quaternion');
    return q.map(x=>x/n);
  }
  function quatSlerp(a,b,t) {
    a=quatNormalize(a); b=quatNormalize(b); t=clamp(t,0,1);
    let dot=a.reduce((s,x,i)=>s+x*b[i],0);
    if(dot<0){b=b.map(x=>-x);dot=-dot}
    if(dot>.9995)return quatNormalize(a.map((x,i)=>mix(x,b[i],t)));
    const theta=Math.acos(clamp(dot,-1,1)), denom=Math.sin(theta);
    return a.map((x,i)=>(Math.sin((1-t)*theta)*x+Math.sin(t*theta)*b[i])/denom);
  }
  function quatRotate(q,p) {
    const [x,y,z,w]=quatNormalize(q), [a,b,c]=p;
    // q * (p,0) * conjugate(q)
    const tx=2*(y*c-z*b), ty=2*(z*a-x*c), tz=2*(x*b-y*a);
    return [a+w*tx+y*tz-z*ty,b+w*ty+z*tx-x*tz,c+w*tz+x*ty-y*tx];
  }
  function catmullRom(points, t) {
    if(points.length<2) throw new Error('At least two points required');
    t=clamp(t,0,1)*(points.length-1);
    const i=Math.min(Math.floor(t),points.length-2), u=t-i;
    const p0=points[Math.max(0,i-1)],p1=points[i],p2=points[i+1],p3=points[Math.min(points.length-1,i+2)];
    return p1.map((v,j)=>.5*((2*v)+(-p0[j]+p2[j])*u+
      (2*p0[j]-5*v+4*p2[j]-p3[j])*u*u+(-p0[j]+3*v-3*p2[j]+p3[j])*u*u*u));
  }
  function arcLengthTable(points, samples=300) {
    if(!(samples>=1 && Number.isInteger(samples))) throw new Error('Invalid sample count');
    const lengths=[0];let previous=catmullRom(points,0),sum=0;
    for(let i=1;i<=samples;i++){
      const next=catmullRom(points,i/samples);
      sum+=Math.hypot(...next.map((x,j)=>x-previous[j]));lengths.push(sum);previous=next;
    }
    return {lengths,total:sum};
  }
  function distanceParameter(table, fraction) {
    const {lengths,total}=table;
    if(total===0)return 0;
    const d=clamp(fraction,0,1)*total;
    let lo=0,hi=lengths.length-1;
    while(hi-lo>1){const mid=(lo+hi)>>1;if(lengths[mid]<d)lo=mid;else hi=mid}
    const span=lengths[hi]-lengths[lo];
    return (lo+(span? (d-lengths[lo])/span:0))/(lengths.length-1);
  }
  // A two-link leg during one planted-foot interval, in world coordinates.
  function footContact(t, travel) {
    t=clamp(t,0,1);
    const root=[travel*(t-.5),1.25], a=.8, b=.7;
    const initial=twoBone(travel*.5,-root[1],a,b,-1);
    const fixed=forwardChain([a,b],[initial.shoulder,initial.elbow]);
    const locked=twoBone(-root[0],-root[1],a,b,-1);
    const world=p=>[root[0]+p[0],root[1]+p[1]];
    return {root, sliding:[world(fixed[1]),world(fixed[2])],
      planted:[world(locked.joint),world(locked.end)], reachable:locked.reachable};
  }
  // Sample a sequence of interrupted crossfades. A new transition starts
  // from the weights actually reached at its start time.
  function blendSequence(time, changes, fade, count) {
    if(!(fade>0 && Number.isInteger(count) && count>0) || !changes.length || changes[0].at!==0)
      throw new Error('Invalid blend sequence');
    let start=Array(count).fill(0), target=changes[0].state, since=0;
    if(!Number.isInteger(target) || target<0 || target>=count) throw new Error('Invalid state');
    start[target]=1;
    const sample=t=>start.map((w,i)=>mix(w,i===target?1:0,ease((t-since)/fade,'smooth')));
    let previous=0;
    for(const change of changes.slice(1)){
      if(change.at<previous || !Number.isInteger(change.state) || change.state<0 || change.state>=count)
        throw new Error('Invalid transition');
      previous=change.at;
      if(change.at>time) break;
      start=sample(change.at);target=change.state;since=change.at;
    }
    return sample(Math.max(0,time));
  }
  // Return marker crossings for a looping clip. Time is unwrapped.
  // Forward intervals are (from,to], reverse intervals are [to,from).
  function markerCrossings(from, to, duration, markers) {
    if(!(duration>0) || !Number.isFinite(from) || !Number.isFinite(to) ||
      markers.some(m=>!(m.time>=0 && m.time<duration))) throw new Error('Invalid marker interval');
    if(from===to)return [];
    const forward=to>from, low=Math.floor(Math.min(from,to)/duration), high=Math.floor(Math.max(from,to)/duration);
    if(high-low>10000) throw new Error('Marker interval too large');
    const result=[];
    for(let cycle=low;cycle<=high;cycle++)for(const marker of markers){
      const at=cycle*duration+marker.time;
      if(forward ? at>from && at<=to : at>=to && at<from) result.push({name:marker.name,at});
    }
    return result.sort((a,b)=>forward?a.at-b.at:b.at-a.at);
  }
  function nearestPose(query, candidates, scales, weights, currentClip, switchPenalty=0) {
    if(!candidates.length || query.length!==scales.length || query.length!==weights.length ||
      scales.some(s=>!(s>0)) || weights.some(w=>w<0) || switchPenalty<0)
      throw new Error('Invalid pose search');
    let best=null, cost=Infinity;
    for(const candidate of candidates){
      if(candidate.features.length!==query.length) throw new Error('Feature size mismatch');
      let c=candidate.clip===currentClip?0:switchPenalty;
      for(let i=0;i<query.length;i++) c+=weights[i]*((candidate.features[i]-query[i])/scales[i])**2;
      if(c<cost){best=candidate;cost=c}
    }
    return {pose:best,cost};
  }
  function locomotionStudy(t, desiredSpeed) {
    const phase=2*Math.PI*t, turn=Math.sin(phase)*.8;
    const foot=(p,stride)=>[stride*Math.sin(p),.2*Math.max(0,Math.cos(p))];
    const query=[desiredSpeed,turn,...foot(phase,.45)];
    const candidates=[];
    for(const [clip,speed,rate,stride] of [['Walk',1.5,1,.45],['Run',3.5,1.6,.72],['Turn',.7,.8,.28]]){
      for(let i=0;i<16;i++){
        const p=2*Math.PI*i/16;
        for(const yaw of (clip==='Turn'?[-.8,.8]:[0])){
          candidates.push({clip,phase:p,rate,features:[speed,yaw,...foot(p,stride)]});
        }
      }
    }
    return nearestPose(query,candidates,[2,1,.6,.2],[1,1,1,1],'Walk',.12);
  }
  function poseError(a,b) {
    const position=Math.hypot(...a.position.map((x,i)=>x-b.position[i]));
    const qa=quatNormalize(a.rotation),qb=quatNormalize(b.rotation);
    const dot=Math.abs(qa.reduce((s,x,i)=>s+x*qb[i],0));
    return {position,rotation:2*Math.acos(clamp(dot,-1,1))};
  }
  function interpolatePose(a,b,time) {
    const t=clamp((time-a.time)/(b.time-a.time),0,1);
    return {time,position:a.position.map((x,i)=>mix(x,b.position[i],t)),
      rotation:quatSlerp(a.rotation,b.rotation,t)};
  }
  // Reduce sampled transforms while retaining explicitly required key indices.
  function reduceTrack(keys, positionTolerance, rotationTolerance, required=[]) {
    if(keys.length<2 || !(positionTolerance>0 && rotationTolerance>0) ||
      keys.some((k,i)=>i>0 && !(k.time>keys[i-1].time))) throw new Error('Invalid track');
    if(required.some(i=>!Number.isInteger(i)||i<0||i>=keys.length)) throw new Error('Invalid required key');
    const keep=new Set([0,keys.length-1,...required]);
    function split(lo,hi){
      let worst=1,index=-1;
      for(let i=lo+1;i<hi;i++){
        const err=poseError(keys[i],interpolatePose(keys[lo],keys[hi],keys[i].time));
        const score=Math.max(err.position/positionTolerance,err.rotation/rotationTolerance);
        if(score>worst){worst=score;index=i}
      }
      if(index>=0){keep.add(index);split(lo,index);split(index,hi)}
    }
    const fixed=[...keep].sort((a,b)=>a-b);
    for(let i=1;i<fixed.length;i++)split(fixed[i-1],fixed[i]);
    return [...keep].sort((a,b)=>a-b).map(i=>keys[i]);
  }
  function sampleTrack(keys,time) {
    if(time<=keys[0].time)return keys[0];
    if(time>=keys[keys.length-1].time)return keys[keys.length-1];
    let lo=0,hi=keys.length-1;
    while(hi-lo>1){const mid=(lo+hi)>>1;if(keys[mid].time<=time)lo=mid;else hi=mid}
    return interpolatePose(keys[lo],keys[hi],time);
  }
  function compressionStudy() {
    return Array.from({length:61},(_,i)=>{
      const t=i/60, a=.7*Math.sin(2*Math.PI*t)+.04*Math.sin(18*Math.PI*t);
      return {time:t,position:[2*t,.15*Math.sin(2*Math.PI*t)+.018*Math.sin(26*Math.PI*t),0],
        rotation:[0,0,Math.sin(a/2),Math.cos(a/2)]};
    });
  }
  function lowPass(samples, dt, tau) {
    if(!(dt>0 && tau>0))throw new Error('Invalid filter interval');
    const alpha=1-Math.exp(-dt/tau), out=[];
    for(const x of samples)out.push(out.length?mix(out[out.length-1],x,alpha):x);
    return out;
  }
  function centeredAverage(samples, radius) {
    if(!Number.isInteger(radius)||radius<0)throw new Error('Invalid window');
    return samples.map((_,i)=>{
      const lo=Math.max(0,i-radius),hi=Math.min(samples.length-1,i+radius);
      let sum=0;for(let j=lo;j<=hi;j++)sum+=samples[j];
      return sum/(hi-lo+1);
    });
  }
  function mocapStudy(radius) {
    const clean=Array.from({length:121},(_,i)=>Math.sin(2*Math.PI*i/60));
    const raw=clean.map((x,i)=>x+.22*Math.sin(2*Math.PI*i/5)+.12*Math.sin(2*Math.PI*i/3));
    const causal=lowPass(raw,1/60,Math.max(1,radius)/60);
    const offline=centeredAverage(raw,radius);
    return {clean,raw,causal,offline};
  }
  return { clamp, mix, ease, twoBone, wave, bounce, bezierTime, springExact, springStep,
    forwardChain, retargetAngles, spriteFrame, quatNormalize, quatSlerp, quatRotate,
    catmullRom, arcLengthTable, distanceParameter, footContact, blendSequence, markerCrossings,
    nearestPose, locomotionStudy, poseError, interpolatePose, reduceTrack, sampleTrack, compressionStudy,
    lowPass, centeredAverage, mocapStudy };
});
