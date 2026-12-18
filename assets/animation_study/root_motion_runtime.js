/* Planar root-motion integration with a single collision plane. */
(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;else root.RootMotionRuntime=api;
})(globalThis,function(){
  'use strict';
  const wrap=a=>Math.atan2(Math.sin(a),Math.cos(a));
  function compose(a,b){
    const c=Math.cos(a.yaw),s=Math.sin(a.yaw);
    return {x:a.x+c*b.x-s*b.y,y:a.y+s*b.x+c*b.y,yaw:a.yaw+b.yaw};
  }
  function inverse(a){
    const c=Math.cos(a.yaw),s=Math.sin(a.yaw);
    return {x:-c*a.x-s*a.y,y:s*a.x-c*a.y,yaw:-a.yaw};
  }
  function prepare(track){
    if(!track||!(track.fps>0)||!Array.isArray(track.samples)||track.samples.length<2)throw Error('Invalid track');
    const first=track.samples[0],origin=inverse(first);
    const samples=track.samples.map(row=>compose(origin,row));
    return {fps:track.fps,samples,duration:(samples.length-1)/track.fps};
  }
  function at(track,time){
    const t=Math.max(0,Math.min(track.duration,time))*track.fps;
    const i=Math.min(track.samples.length-2,Math.floor(t)),u=t-i;
    const a=track.samples[i],b=track.samples[i+1];
    return {x:a.x+(b.x-a.x)*u,y:a.y+(b.y-a.y)*u,yaw:a.yaw+wrap(b.yaw-a.yaw)*u};
  }
  function simulate(track,{fps=60,wall=false,wallY=-1.5,radius=.18}={}){
    if(!Number.isFinite(fps)||fps<=0||!Number.isFinite(wallY)||!Number.isFinite(radius)||radius<0)
      throw Error('Invalid simulation settings');
    const limit=wallY+radius;
    if(wall&&limit>0)throw Error('Wall overlaps starting root');
    let pose={x:0,y:0,yaw:0},previous=at(track,0),hits=0,discarded=0;
    const frames=[{time:0,pose:{...pose},desired:previous,hit:false}];
    for(let i=1;i<=Math.ceil(track.duration*fps);i++){
      const time=Math.min(track.duration,i/fps),next=at(track,time);
      const delta=compose(inverse(previous),next);
      let proposed=compose(pose,delta),hit=false;
      if(wall&&proposed.y<limit){
        discarded+=limit-proposed.y;
        proposed={...proposed,y:limit};hit=true;hits++;
      }
      pose=proposed;previous=next;
      frames.push({time,pose:{...pose},desired:next,hit});
    }
    return {frames,hits,discarded};
  }
  return {compose,inverse,prepare,at,simulate};
});
