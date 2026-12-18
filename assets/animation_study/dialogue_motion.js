(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;else root.DialogueMotion=api;
})(globalThis,function(){
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
  const smooth=t=>{t=clamp(t,0,1);return t*t*(3-2*t)};
  function weightsAt(cues,mapping,timeMs){
    let current=mapping[cues[0].viseme]||'neutral';
    for(let i=1;i<cues.length;i++){
      const cue=cues[i],previous=cues[i-1],next=cues[i+1];
      const start=cue.timeMs-Math.min(35,(cue.timeMs-previous.timeMs)*.45);
      const end=cue.timeMs+Math.min(12,((next?next.timeMs:cue.timeMs+60)-cue.timeMs)*.2);
      const target=mapping[cue.viseme]||'neutral';
      if(timeMs<start)break;
      if(timeMs<end){
        const t=smooth((timeMs-start)/(end-start));
        if(current===target)return {[current]:1};
        return {[current]:1-t,[target]:t};
      }
      current=target;
    }
    return {[current]:1};
  }
  function dimensions(weights,shapes){
    let width=0,height=0;
    for(const [name,w] of Object.entries(weights)){
      width+=w*shapes[name][0];height+=w*shapes[name][1];
    }
    return {width,height};
  }
  function blink(t,centers=[.57,1.68]){
    let close=0;
    for(const center of centers)close=Math.max(close,1-smooth(Math.abs(t-center)/.075));
    return close;
  }
  function cueAt(cues,ms){
    let active=cues[0];
    for(const cue of cues){if(cue.timeMs>ms)break;active=cue}
    return active;
  }
  return {weightsAt,dimensions,blink,cueAt};
});
