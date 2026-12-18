(function(root,factory){
  const api=factory(typeof module==='object'&&module.exports?require('./pose_layers'):root.PoseLayers);
  if(typeof module==='object'&&module.exports)module.exports=api;else root.FishOffsetStudy=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(P){
  'use strict';
  const Z=a=>P.axis([0,0,1],a);
  function errorDegrees(a,b){
    const dot=Math.abs(a.reduce((sum,v,i)=>sum+v*b[i],0));
    return 2*Math.acos(Math.min(1,dot))*180/Math.PI;
  }
  function simulate({clip='keyed',stride=4,frames=60,offset=3.96,vary=false}={}){
    let base=P.identity,naive=P.identity,skip=P.identity;
    const rows=[];
    for(let frame=0;frame<frames;frame++){
      const throttled=clip!=='none'&&frame%stride!==0;
      const fresh=clip==='keyed'&&!throttled;
      if(fresh){
        base=Z(0.2*Math.sin(frame*0.15));
        naive=base;skip=base;
      }
      const delta=Z(offset*Math.PI/180*(vary?Math.cos(frame*0.12):1));
      const expected=P.multiply(base,delta);
      naive=P.multiply(naive,delta);
      if(!throttled)skip=P.multiply(skip,delta);
      // The owner supplies an independent baseline for unkeyed or absent tracks.
      const owned=P.multiply(base,delta);
      rows.push({frame,fresh,throttled,expected,naive,skip,owned,
        errors:[naive,skip,owned].map(q=>errorDegrees(q,expected))});
    }
    return rows;
  }
  const X=a=>P.axis([1,0,0],a);
  function xyz(x,y,z){return P.multiply(P.multiply(X(x),P.axis([0,1,0],y)),Z(z));}
  function zAngle(q){
    const [x,y,z,w]=q;
    return Math.atan2(2*(w*z-x*y),1-2*(y*y+z*z));
  }
  function flatRemap(q,bend,pitchScale=.72){
    return xyz(zAngle(q)*pitchScale,0,bend);
  }
  function simulateFlat({clip='keyed',stride=4,frames=60,bend=12,vary=false}={}){
    let base=P.identity,naive=P.identity,skip=P.identity;
    const rows=[];
    for(let frame=0;frame<frames;frame++){
      const throttled=clip!=='none'&&frame%stride!==0;
      if(clip==='keyed'&&!throttled){
        base=xyz(0,0,.25*Math.sin(frame*.15));
        naive=base;skip=base;
      }
      const angle=bend*Math.PI/180*(vary?Math.cos(frame*.12):1);
      const expected=flatRemap(base,angle);
      naive=flatRemap(naive,angle);
      if(!throttled)skip=flatRemap(skip,angle);
      rows.push({frame,throttled,expected,naive,skip,
        errors:[naive,skip,expected].map(q=>errorDegrees(q,expected))});
    }
    return rows;
  }
  return {simulate,errorDegrees,xyz,zAngle,flatRemap,simulateFlat};
});
