(function(root,factory){
  const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.CurveStudy=api;
})(globalThis,function(){
  'use strict';
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x)),mix=(a,b,t)=>a+(b-a)*t;
  const bez=(a,b,c,d,u)=>{const v=1-u;return v*v*v*a+3*v*v*u*b+3*v*u*u*c+u*u*u*d};
  const deriv=(a,b,c,d,u)=>3*((1-u)**2*(b-a)+2*(1-u)*u*(c-b)+u*u*(d-c));
  function auto(keys){
    const sec=keys.slice(1).map((k,i)=>(k.v-keys[i].v)/(k.t-keys[i].t));
    const slopes=keys.map((_,i)=>i===0?sec[0]:i===keys.length-1?sec.at(-1):
      sec[i-1]*sec[i]<=0?0:2*sec[i-1]*sec[i]/(sec[i-1]+sec[i]));
    return keys.map((k,i)=>{
      const l=i? (k.t-keys[i-1].t)/3:(keys[1].t-k.t)/3;
      const r=i<keys.length-1?(keys[i+1].t-k.t)/3:l;
      return {t:k.t,v:k.v,left:[k.t-l,k.v-slopes[i]*l],right:[k.t+r,k.v+slopes[i]*r]};
    });
  }
  function preset(name='overshoot'){
    const k=auto([{t:0,v:.25},{t:.6,v:1.25},{t:1.1,v:1.25},{t:1.8,v:.25}]);
    if(name==='overshoot'){k[1].right[1]=1.72;k[2].left[1]=1.58;}
    else if(name!=='clamped')throw Error('Unknown preset');
    return k;
  }
  function segment(keys,t){
    let i=0;while(i<keys.length-2&&t>=keys[i+1].t)i++;
    return [keys[i],keys[i+1],i];
  }
  function sample(keys,t,mode='bezier'){
    if(!Number.isFinite(t)||!['bezier','linear','constant'].includes(mode))throw Error('Invalid sample');
    const [a,b]=segment(keys,t);
    if(t<keys[0].t)return {value:keys[0].v,velocity:0};
    if(t>keys.at(-1).t||(t===keys.at(-1).t&&mode==='constant'))return {value:keys.at(-1).v,velocity:0};
    if(mode==='constant')return {value:a.v,velocity:0};
    if(mode==='linear')return {value:mix(a.v,b.v,(t-a.t)/(b.t-a.t)),velocity:(b.v-a.v)/(b.t-a.t)};
    let lo=0,hi=1;
    for(let i=0;i<48;i++){
      const u=(lo+hi)/2;
      if(bez(a.t,a.right[0],b.left[0],b.t,u)<t)lo=u;else hi=u;
    }
    const u=(lo+hi)/2,dx=deriv(a.t,a.right[0],b.left[0],b.t,u);
    return {value:bez(a.v,a.right[1],b.left[1],b.v,u),
      velocity:Math.abs(dx)>1e-12?deriv(a.v,a.right[1],b.left[1],b.v,u)/dx:0};
  }
  function extrema(keys,mode='bezier'){
    let min=Infinity,max=-Infinity,overshoot=0;
    for(let i=0;i<keys.length-1;i++){
      const a=keys[i],b=keys[i+1],values=[a.v,b.v];
      if(mode==='bezier'){
        const p=a.v,q=a.right[1],r=b.left[1],s=b.v;
        // Derivative divided by three is A*u² + B*u + C.
        const A=-p+3*q-3*r+s,B=2*(p-2*q+r),C=q-p;
        let roots=[];
        if(Math.abs(A)<1e-12){if(Math.abs(B)>1e-12)roots=[-C/B];}
        else{const d=B*B-4*A*C;if(d>=0)roots=[(-B-Math.sqrt(d))/(2*A),(-B+Math.sqrt(d))/(2*A)];}
        for(const u of roots)if(u>0&&u<1)values.push(bez(p,q,r,s,u));
      }
      const low=Math.min(...values),high=Math.max(...values);
      min=Math.min(min,low);max=Math.max(max,high);
      overshoot=Math.max(overshoot,Math.min(a.v,b.v)-low,high-Math.max(a.v,b.v));
    }
    return {min,max,overshoot};
  }
  return {bez,deriv,auto,preset,sample,extrema};
});
