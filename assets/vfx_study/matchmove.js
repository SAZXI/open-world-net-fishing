// Known-geometry camera pose fitting for a synthetic matchmove study.
function projectTrack(point,pose,focal=420) {
  const [rx,ry,rz,tx,ty,tz]=pose;
  let [x,y,z]=point;
  [y,z]=[Math.cos(rx)*y-Math.sin(rx)*z,Math.sin(rx)*y+Math.cos(rx)*z];
  [x,z]=[Math.cos(ry)*x+Math.sin(ry)*z,-Math.sin(ry)*x+Math.cos(ry)*z];
  [x,y]=[Math.cos(rz)*x-Math.sin(rz)*y,Math.sin(rz)*x+Math.cos(rz)*y];
  z+=tz;
  return [400+focal*(x+tx)/z,225-focal*(y+ty)/z];
}
function solveLinearTrack(a,b) {
  const n=b.length,m=a.map((r,i)=>[...r,b[i]]);
  for(let k=0;k<n;k++) {
    let p=k;
    for(let i=k+1;i<n;i++) if(Math.abs(m[i][k])>Math.abs(m[p][k])) p=i;
    if(Math.abs(m[p][k])<1e-12) throw new Error("Degenerate camera fit");
    [m[k],m[p]]=[m[p],m[k]];
    const d=m[k][k];
    for(let j=k;j<=n;j++) m[k][j]/=d;
    for(let i=0;i<n;i++) if(i!==k) {
      const f=m[i][k];
      for(let j=k;j<=n;j++) m[i][j]-=f*m[k][j];
    }
  }
  return m.map(r=>r[n]);
}
function fitTrack(points,observed,focal) {
  const pose=[0,0,0,0,0,0],epsilon=1e-5;
  for(let iter=0;iter<20;iter++) {
    const a=Array.from({length:6},()=>Array(6).fill(0)),b=Array(6).fill(0);
    for(let i=0;i<points.length;i++) {
      const base=projectTrack(points[i],pose,focal);
      const jac=pose.map((_,j)=>{
        const pert=pose.slice();pert[j]+=epsilon;
        return projectTrack(points[i],pert,focal).map((v,k)=>(v-base[k])/epsilon);
      });
      for(let j=0;j<6;j++) for(let k=0;k<2;k++) {
        b[j]+=jac[j][k]*(observed[i][k]-base[k]);
        for(let l=0;l<6;l++) a[j][l]+=jac[j][k]*jac[l][k];
      }
    }
    for(let j=0;j<6;j++) a[j][j]+=.001;
    const delta=solveLinearTrack(a,b);
    for(let j=0;j<6;j++) pose[j]+=delta[j];
    if(Math.hypot(...delta)<1e-8) break;
  }
  return pose;
}
function errorTrack(points,observed,pose,focal) {
  let sum=0;
  points.forEach((p,i)=>{
    const q=projectTrack(p,pose,focal);
    sum+=(q[0]-observed[i][0])**2+(q[1]-observed[i][1])**2;
  });
  return Math.sqrt(sum/points.length);
}
function makeTrack(noise=0,flat=false) {
  const pose=[.05,.12,-.04,.25,-.1,.5],points=[],observed=[];
  const random=i=>{const n=Math.sin(i*127.1+31.7)*43758.5453;return n-Math.floor(n);};
  for(let i=0;i<24;i++) {
    const p=[(i%6-2.5)*.72,(Math.floor(i/6)-1.5)*.65,flat?6:4+random(i+30)*4];
    points.push(p);
    const q=projectTrack(p,pose,420);
    observed.push([q[0]+(random(i+60)*2-1)*noise,q[1]+(random(i+90)*2-1)*noise]);
  }
  return {points,observed,pose};
}
if(typeof module!=="undefined" && module.exports)
  module.exports={projectTrack,fitTrack,errorTrack,makeTrack};
