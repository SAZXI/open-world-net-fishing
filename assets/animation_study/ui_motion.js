(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.UIMotion=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  'use strict';
  class Channel {
    constructor({mode='spring',reduced=false,frequency=14,duration=.3}={}){
      if(!['spring','tween'].includes(mode)||!(frequency>0&&duration>0))throw Error('Invalid motion settings');
      Object.assign(this,{mode,reduced,frequency,duration,start:0,x:0,v:0,target:0});
    }
    sample(time){
      const dt=Math.max(0,time-this.start), d=this.x-this.target;
      if(this.reduced)return {x:this.target,v:0,done:true};
      if(this.mode==='tween'){
        const u=Math.min(1,dt/this.duration), s=u*u*(3-2*u);
        return {x:this.x+(this.target-this.x)*s,v:(this.target-this.x)*6*u*(1-u)/this.duration,done:u===1};
      }
      const w=this.frequency, b=this.v+w*d, decay=Math.exp(-w*dt);
      const x=this.target+(d+b*dt)*decay, v=(this.v-w*b*dt)*decay;
      const done=Math.abs(x-this.target)<1e-4&&Math.abs(v)<1e-3;
      return done?{x:this.target,v:0,done:true}:{x,v,done:false};
    }
    retarget(target,time){
      if(!Number.isFinite(target)||!Number.isFinite(time))throw Error('Invalid target or time');
      const current=this.sample(time);
      this.start=time;this.target=target;
      this.x=this.reduced?target:current.x;this.v=this.reduced?0:current.v;
    }
    setReduced(reduced,time){
      const current=this.sample(time);
      this.reduced=Boolean(reduced);this.start=time;
      this.x=this.reduced?this.target:current.x;this.v=this.reduced?0:current.v;
    }
    setMode(mode,time){
      if(!['spring','tween'].includes(mode))throw Error('Invalid mode');
      const current=this.sample(time);
      this.mode=mode;this.start=time;this.x=current.x;this.v=current.v;
    }
  }
  return {Channel};
});
