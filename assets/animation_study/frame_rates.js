(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.FrameRates=api;
})(globalThis,function(){
  'use strict';
  function rate(r){
    const [n,d]=Array.isArray(r)?r:[r,1];
    if(!Number.isSafeInteger(n)||!Number.isSafeInteger(d)||n<=0||d<=0)throw Error('Invalid frame rate');
    return [BigInt(n),BigInt(d)];
  }
  function sourceFrame(frame,sourceRate,outputRate){
    if(!Number.isSafeInteger(frame)||frame<0)throw Error('Invalid frame');
    const [sn,sd]=rate(sourceRate),[on,od]=rate(outputRate);
    const numerator=BigInt(frame)*sn*od,denominator=sd*on;
    return {index:Number(numerator/denominator),fraction:Number(numerator%denominator)/Number(denominator)};
  }
  const wrap=a=>Math.atan2(Math.sin(a),Math.cos(a));
  function interpolate(a,b,t,shortest=true){return a+(shortest?wrap(b-a):b-a)*t;}
  function alias(revolutionsPerSecond,spokes,fps){
    if(!(Number.isInteger(spokes)&&spokes>0&&fps>0))throw Error('Invalid wheel sampling');
    const patternHz=revolutionsPerSecond*spokes;
    const apparentHz=patternHz-Math.round(patternHz/fps)*fps;
    return {patternHz,apparentHz,apparentRps:apparentHz/spokes};
  }
  return {sourceFrame,wrap,interpolate,alias};
});
