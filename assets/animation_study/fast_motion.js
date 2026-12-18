/* Path sampling for a half-second stylized lure pass. Times are seconds. */
(function(root,factory){
  const api=factory();
  if(typeof module==='object' && module.exports) module.exports=api;
  else root.FastMotion=api;
})(globalThis,function(){
  'use strict';
  const duration=.5;
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
  function pose(time){
    if(!Number.isFinite(time)) throw Error('Time must be finite');
    const t=clamp(time,0,duration)/duration;
    const dx=640,dy=-125*Math.PI*Math.cos(Math.PI*t),length=Math.hypot(dx,dy);
    return {x:80+640*t,y:235-125*Math.sin(Math.PI*t),
      angle:Math.atan2(dy,dx),nx:-dy/length,ny:dx/length};
  }
  function frameCount(fps){
    if(![12,24,30,60].includes(fps)) throw Error('Unsupported frame rate');
    return Math.round(duration*fps)+1;
  }
  function frameTime(frame,fps){
    const n=frameCount(fps);
    if(!Number.isInteger(frame)||frame<0||frame>=n) throw Error('Invalid frame');
    return frame/fps;
  }
  function shutterTimes(time,fps,shutter,samples=16){
    frameCount(fps);
    if(!Number.isFinite(time)||time<0||time>duration||!Number.isFinite(shutter)||
      shutter<0||shutter>1||!Number.isInteger(samples)||samples<1) throw Error('Invalid shutter');
    const half=shutter/(2*fps);
    const a=clamp(time-half,0,duration),b=clamp(time+half,0,duration);
    return Array.from({length:samples},(_,i)=>a+(b-a)*(i+.5)/samples);
  }
  function smearTimes(time,fps,strength,segments=20){
    frameCount(fps);
    if(!Number.isFinite(time)||time<0||time>duration||!Number.isFinite(strength)||
      strength<0||strength>3||!Number.isInteger(segments)||segments<1) throw Error('Invalid smear');
    const start=Math.max(0,time-strength/fps);
    return Array.from({length:segments+1},(_,i)=>start+(time-start)*i/segments);
  }
  function ribbon(times){
    return times.map((t,i)=>{
      const p=pose(t),u=times.length===1?1:i/(times.length-1);
      const width=13*Math.sin(Math.PI*u)**.8;
      return {x:p.x,y:p.y,nx:p.nx,ny:p.ny,width};
    });
  }
  return {duration,pose,frameCount,frameTime,shutterTimes,smearTimes,ribbon};
});
