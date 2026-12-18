(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.CueSync=api;
})(globalThis,function(){
  'use strict';
  const fps=24,duration=2;
  const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
  function frameTime(frame){
    if(!Number.isInteger(frame)||frame<1||frame>48)throw Error('Invalid frame');
    return (frame-1)/fps;
  }
  function audioTime(videoTime,delayMs){
    if(!Number.isFinite(videoTime)||!Number.isFinite(delayMs))throw Error('Invalid sync time');
    return videoTime-delayMs/1000;
  }
  function frameSeekTime(frame){return frameTime(frame)+.5/fps;}
  function cueTime(frame,delayMs){return frameTime(frame)+delayMs/1000;}
  function state(videoTime,delayMs){
    const t=audioTime(videoTime,delayMs);
    return {active:t>=0&&t<duration,time:clamp(t,0,duration)};
  }
  return {fps,duration,frameTime,frameSeekTime,audioTime,cueTime,state};
});
