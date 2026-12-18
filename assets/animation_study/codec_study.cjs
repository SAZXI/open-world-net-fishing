const C=require('./rotation_codec'),P=require('./pose_layers'),M=require('./motion_math');
const lengths=[.45,.35,.2],frames=180;
const poses=Array.from({length:frames},(_,f)=>lengths.map((_,j)=>{
  const t=f/60;
  return P.multiply(P.axis([1,0,0],(.4+j*.15)*Math.sin(4*Math.PI*t-j*.5)),
    P.axis([0,0,1],.3*Math.cos(2*Math.PI*t+j*.7)));
}));
function tip(pose){
  let q=P.identity,p=[0,0,0];
  pose.forEach((local,i)=>{q=P.multiply(q,local);const d=M.quatRotate(q,[0,lengths[i],0]);p=p.map((v,j)=>v+d[j]);});
  return p;
}
const flat=poses.flat(),rawBytes=flat.length*4*4;
const results=[];
for(const bits of [8,12,16]){
  const stream=C.encode(flat,bits),decoded=C.decode(stream,flat.length,bits);
  let maxAngle=0,maxTip=0,sumSq=0;
  for(let f=0;f<frames;f++){
    const pose=decoded.slice(f*3,f*3+3),a=tip(poses[f]),b=tip(pose);
    const error=Math.hypot(...a.map((v,i)=>v-b[i]));maxTip=Math.max(maxTip,error);sumSq+=error*error;
    pose.forEach((q,j)=>{maxAngle=Math.max(maxAngle,C.error(q,poses[f][j]));});
  }
  results.push({bits,bytes:stream.length,maxAngle,maxTip,rmsTip:Math.sqrt(sumSq/frames)});
}
console.log(JSON.stringify({frames,joints:3,rawBytes,results},null,2));
