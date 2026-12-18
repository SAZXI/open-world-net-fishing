(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.SplashStudy=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  'use strict';
  function random(seed,index){
    let x=(seed^Math.imul(index+1,0x9e3779b9))>>>0;
    x=Math.imul(x^(x>>>16),0x21f0aaad);x=Math.imul(x^(x>>>15),0x735a2d97);
    return ((x^(x>>>15))>>>0)/4294967296;
  }
  function position(p,age){
    const k=p.drag, g=-9.81;
    const a=k<1e-6?age:-Math.expm1(-k*age)/k;
    const gravity=k<1e-6?age*age/2:(age-a)/k;
    return [p.velocity[0]*a,p.velocity[1]*a+g*gravity,p.velocity[2]*a];
  }
  function build(seed=42,strength=1){
    if(!(strength>0&&strength<=2))throw Error('Invalid splash strength');
    const burst=Math.round(70*strength), rate=45*strength, duration=.4;
    const count=burst+Math.floor(rate*duration), particles=[];
    for(let i=0;i<count;i++){
      let r=0;const rand=()=>random(seed,8*i+r++);
      const theta=rand()*Math.PI*2, radial=(.6+rand()*1.8)*Math.sqrt(strength);
      const velocity=[Math.cos(theta)*radial,(2.1+rand()*2.7)*Math.sqrt(strength),Math.sin(theta)*radial];
      const p={birth:i<burst?0:(i-burst+1)/rate,velocity,drag:.3+rand()*.9,
        life:.85+rand()*.6,size:.025+rand()*.045,ripple:i%6===0};
      p.hit=null;
      if(position(p,p.life)[1]<=0){
        let lo=1e-8,hi=p.life;
        for(let j=0;j<42;j++){const mid=(lo+hi)/2;if(position(p,mid)[1]>0)lo=mid;else hi=mid;}
        p.hit=(lo+hi)/2;
      }
      particles.push(p);
    }
    return particles;
  }
  function sample(particles,time){
    const drops=[], ripples=[];
    if(time>=0&&time<1.4)ripples.push({position:[0,0,0],radius:.12+time*1.7,alpha:(1-time/1.4)*.8});
    particles.forEach((p,id)=>{
      const age=time-p.birth;if(age<0) return;
      if(age<p.life&&(p.hit===null||age<p.hit)){
        const u=age/p.life;
        drops.push({id,position:position(p,age),size:p.size*(1-.65*u),alpha:Math.min(1,(1-u)*3)});
      }
      if(p.ripple&&p.hit!==null){
        const elapsed=age-p.hit;
        if(elapsed>=0&&elapsed<.65){
          const pos=position(p,p.hit);pos[1]=0;
          ripples.push({position:pos,radius:.04+elapsed*.8,alpha:(1-elapsed/.65)*.55});
        }
      }
    });
    return {drops,ripples};
  }
  function crown(time,strength=1){
    if(time<=0||time>=.55)return [];
    const u=time/.55, envelope=Math.sin(Math.PI*u), radius=.1+1.45*time*Math.sqrt(strength);
    const rim=[],base=[];
    for(let i=0;i<48;i++){
      const a=i*Math.PI*2/48, height=envelope*Math.sqrt(strength)*(.49+.15*Math.cos(8*a)+.08*Math.cos(13*a));
      rim.push([radius*Math.cos(a),height,radius*Math.sin(a)]);
      base.push([radius*.68*Math.cos(a),0,radius*.68*Math.sin(a)]);
    }
    return rim.map((p,i)=>({points:[base[i],base[(i+1)%48],rim[(i+1)%48],p],alpha:envelope*.46}));
  }
  return {position,build,sample,crown};
});
