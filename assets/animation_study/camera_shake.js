(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;else root.CameraShake=api;
})(globalThis,function(){
  'use strict';
  const impacts=[{time:.5,strength:.8},{time:1.15,strength:.55}];
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
  function hash(i,seed){
    let n=(Math.imul(i,374761393)+Math.imul(seed,668265263))|0;
    n=Math.imul(n^(n>>>13),1274126177);n^=n>>>16;
    return (n>>>0)/4294967295*2-1;
  }
  function noise(t,seed){
    const i=Math.floor(t),u=t-i,s=u*u*(3-2*u);
    return hash(i,seed)*(1-s)+hash(i+1,seed)*s;
  }
  function envelope(time,events=impacts){
    let value=0;
    for(const e of events){
      const dt=time-e.time;
      if(dt>=0)value+=e.strength*(1-Math.exp(-dt/.035))*Math.exp(-dt/.32);
    }
    return clamp(value,0,1);
  }
  function sample(time,{amount=1,frequency=7,reduced=false,events=impacts}={}){
    if(!Number.isFinite(time)||!Number.isFinite(amount)||amount<0||amount>1||
      !Number.isFinite(frequency)||frequency<=0||frequency>12)throw Error('Invalid shake settings');
    const e=envelope(time,events),strength=reduced?0:amount*e*e;
    if(strength===0)return {x:0,y:0,roll:0,envelope:e,strength};
    return {x:22*strength*noise(time*frequency,11),
      y:14*strength*noise(time*frequency,29),
      roll:0.035*strength*noise(time*frequency,47),envelope:e,strength};
  }
  return {impacts,noise,envelope,sample};
});
