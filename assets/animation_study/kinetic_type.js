(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;
  else root.KineticType=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  const clamp=x=>Math.max(0,Math.min(1,x));
  const ease=x=>{const t=clamp(x);return t*t*(3-2*t);};
  function split(text,mode='word'){
    if(mode==='grapheme' && typeof Intl.Segmenter==='function')
      return Array.from(new Intl.Segmenter(undefined,{granularity:'grapheme'}).segment(text),x=>x.segment);
    return text.split(/(\s+)/u).filter(Boolean);
  }
  function plan(count,total,stagger,enter=.28,exit=.22,reduced=false){
    if(!Number.isInteger(count)||count<0||![total,stagger,enter,exit].every(Number.isFinite)||
      total<=0||stagger<0||enter<=0||exit<=0||enter+exit>total)throw Error('Invalid timing.');
    const gap=reduced||count<2?0:Math.min(stagger,(total-enter-exit)/(count-1));
    const full=reduced?0:count?enter+(count-1)*gap:0;
    return {count,total,gap,enter,exit,reduced,full,exitStart:reduced?total:total-exit,
      hold:Math.max(0,(reduced?total:total-exit)-full)};
  }
  function sample(p,index,time){
    if(!Number.isInteger(index)||index<0||index>=p.count||!Number.isFinite(time))throw Error('Invalid sample.');
    if(time<0||time>=p.total)return {opacity:0,offset:0};
    if(p.reduced)return {opacity:1,offset:0};
    const inT=ease((time-index*p.gap)/p.enter);
    const outT=ease((time-p.exitStart)/p.exit);
    return {opacity:inT*(1-outT),offset:18*(1-inT)-8*outT};
  }
  function readingEstimate(words,wpm=200){
    if(!Number.isInteger(words)||words<0||!Number.isFinite(wpm)||wpm<=0)throw Error('Invalid reading estimate.');
    return words*60/wpm;
  }
  return {split,plan,sample,readingEstimate};
});
