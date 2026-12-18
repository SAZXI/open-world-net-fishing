(function(root,factory){
  const api=factory(typeof module==='object'&&module.exports?require('./root_motion_runtime.js'):root.RootMotionRuntime);
  if(typeof module==='object'&&module.exports)module.exports=api;else root.WalkFootContacts=api;
})(globalThis,function(R){
  'use strict';
  const sub=(a,b)=>a.map((v,i)=>v-b[i]),add=(a,b)=>a.map((v,i)=>v+b[i]);
  const scale=(a,s)=>a.map(v=>v*s),dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0);
  const norm=a=>Math.hypot(...a),unit=a=>scale(a,1/norm(a));
  function move(p,t){
    const c=Math.cos(t.yaw),s=Math.sin(t.yaw);
    return [t.x+c*p[0]-s*p[1],t.y+s*p[0]+c*p[1],p[2]];
  }
  function solve(hip,knee,ankle,target,limits=null,poleHint=null){
    const upper=norm(sub(knee,hip)),lower=norm(sub(ankle,knee));
    const delta=sub(target,hip),distance=norm(delta);
    const axis=distance>1e-10?scale(delta,1/distance):[0,0,-1];
    let min=Math.abs(upper-lower)+1e-9,max=upper+lower;
    if(limits){
      const reach=deg=>Math.sqrt(Math.max(0,upper*upper+lower*lower+2*upper*lower*Math.cos(deg*Math.PI/180)));
      min=Math.max(min,reach(limits[1]));max=Math.min(max,reach(limits[0]));
    }
    const r=Math.max(min,Math.min(max,distance));
    let pole=sub(sub(knee,hip),scale(axis,dot(sub(knee,hip),axis)));
    if(norm(pole)<1e-9){
      const seed=Math.abs(axis[0])<.8?[1,0,0]:[0,1,0];
      pole=sub(seed,scale(axis,dot(seed,axis)));
    }
    pole=unit(pole);
    if(poleHint&&dot(pole,poleHint)<0)pole=scale(pole,-1);
    const along=(upper*upper-lower*lower+r*r)/(2*r);
    const bend=Math.sqrt(Math.max(0,upper*upper-along*along));
    const newKnee=add(hip,add(scale(axis,along),scale(pole,bend)));
    const end=add(hip,scale(axis,r));
    return {knee:newKnee,ankle:end,error:norm(sub(end,target)),upper,lower,pole};
  }
  function analyze(track,feet,{wall=true,wallY=-1.5,radius=.18,threshold=.025,minFrames=5,releaseFrames=0,kneeLimits=null,continuousPole=false}={}){
    if(feet.fps!==track.fps||feet.frames.length!==track.samples.length)throw Error('Mismatched samples');
    if(!Number.isInteger(releaseFrames)||releaseFrames<0||
      (kneeLimits&&(!(kneeLimits[0]>=0)||!(kneeLimits[1]<=180)||kneeLimits[0]>=kneeLimits[1])))
      throw Error('Invalid correction settings');
    const sim=R.simulate(track,{fps:track.fps,wall,wallY,radius});
    const frames=feet.frames.map((f,i)=>{
      const root=sim.frames[i],correction=R.compose(root.pose,R.inverse(root.desired)),out={};
      for(const side of ['l','r']){
        out[side]=Object.fromEntries(Object.entries(f[side]).map(([name,p])=>[name,move(p,correction)]));
        out[side].contact=false;
      }
      return out;
    });
    const windows=[];
    for(const side of ['l','r']){
      for(let i=0;i<frames.length;){
        if(feet.frames[i][side].toe[2]>threshold){i++;continue;}
        const start=i;
        while(i<frames.length&&feet.frames[i][side].toe[2]<=threshold)i++;
        if(i-start<minFrames)continue;
        const anchor=frames[start][side].toe.slice(),row={side,start,end:i-1,rawDrift:0,lockedDrift:0,unreachable:0};
        for(let j=start;j<i;j++){
          const f=frames[j][side],shift=[anchor[0]-f.toe[0],anchor[1]-f.toe[1],0];
          const target=add(f.ankle,shift),ik=solve(f.hip,f.knee,f.ankle,target,kneeLimits);
          const toe=add(f.toe,sub(ik.ankle,f.ankle));
          const raw=Math.hypot(f.toe[0]-anchor[0],f.toe[1]-anchor[1]);
          const locked=Math.hypot(toe[0]-anchor[0],toe[1]-anchor[1]);
          row.rawDrift=Math.max(row.rawDrift,raw);row.lockedDrift=Math.max(row.lockedDrift,locked);
          if(ik.error>1e-5)row.unreachable++;
          Object.assign(f,{contact:true,anchor,lockedToe:toe,lockedKnee:ik.knee,lockedAnkle:ik.ankle,reachError:ik.error});
        }
        windows.push(row);
        if(releaseFrames){
          const last=frames[i-1][side],offset=sub(last.lockedAnkle,last.ankle);
          for(let n=1;n<=releaseFrames&&i+n-1<frames.length;n++){
            const j=i+n-1;
            if(feet.frames[j][side].toe[2]<=threshold)break;
            const f=frames[j][side],u=n/(releaseFrames+1),weight=1-u*u*(3-2*u);
            const ik=solve(f.hip,f.knee,f.ankle,add(f.ankle,scale(offset,weight)),kneeLimits);
            Object.assign(f,{recovering:true,lockedKnee:ik.knee,lockedAnkle:ik.ankle,
              lockedToe:add(f.toe,sub(ik.ankle,f.ankle)),reachError:ik.error});
          }
        }
      }
    }
    if(continuousPole){
      for(const side of ['l','r']){
        let pole=null;
        for(const frame of frames){
          const f=frame[side],target=f.lockedAnkle||f.ankle;
          const ik=solve(f.hip,f.knee,f.ankle,target,kneeLimits,pole);
          pole=ik.pole;
          Object.assign(f,{limited:true,lockedKnee:ik.knee,lockedAnkle:ik.ankle,
            lockedToe:add(f.toe,sub(ik.ankle,f.ankle)),reachError:ik.error});
        }
      }
    }
    return {frames,windows,simulation:sim};
  }
  function releaseJump(study){
    let max=0;
    for(const w of study.windows){
      const a=study.frames[w.end][w.side],b=study.frames[w.end+1]?.[w.side];
      if(!b)continue;
      const before=sub(a.lockedAnkle,a.ankle);
      const after=b.recovering?sub(b.lockedAnkle,b.ankle):[0,0,0];
      max=Math.max(max,norm(sub(before,after)));
    }
    return max;
  }
  return {solve,analyze,releaseJump};
});
