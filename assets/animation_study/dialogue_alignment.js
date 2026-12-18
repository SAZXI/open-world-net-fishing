(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;else root.DialogueAlignment=api;
})(globalThis,function(){
  'use strict';
  function validate(take,duration){
    if(!take||!Array.isArray(take.cues)||!take.cues.length||!Number.isFinite(duration)||duration<=0)
      throw Error('Invalid take');
    take.cues.forEach((c,i)=>{
      if(!Number.isFinite(c.timeMs)||c.timeMs<0||c.timeMs>=duration||
        (i&&c.timeMs<=take.cues[i-1].timeMs)||!Number.isInteger(c.viseme)||c.viseme<0||c.viseme>21)
        throw Error('Invalid cue '+i);
    });
    return take;
  }
  function moveCue(take,index,time,duration){
    validate(take,duration);
    if(!Number.isInteger(index)||index<0||index>=take.cues.length||!Number.isFinite(time))throw Error('Invalid edit');
    const lo=index?Math.ceil(take.cues[index-1].timeMs+1):0;
    const hi=index+1<take.cues.length?Math.floor(take.cues[index+1].timeMs-1):Math.ceil(duration)-1;
    if(lo>hi)throw Error('No space for cue');
    const cues=take.cues.map(c=>({...c}));
    cues[index].timeMs=Math.max(lo,Math.min(hi,Math.round(time)));
    return {...take,cues};
  }
  function exportTake(take,duration){
    validate(take,duration);
    return {...take,cues:take.cues.map((c,i)=>({...c,
      durationMs:(i+1<take.cues.length?take.cues[i+1].timeMs:duration)-c.timeMs,
      next:i+1<take.cues.length?take.cues[i+1].viseme:0}))};
  }
  return {validate,moveCue,exportTake};
});
