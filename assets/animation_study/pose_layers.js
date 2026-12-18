(function(root,factory){
  const api=factory(typeof module==='object'&&module.exports?require('./motion_math'):root.MotionMath);
  if(typeof module==='object'&&module.exports)module.exports=api;else root.PoseLayers=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(M){
  'use strict';
  const identity=[0,0,0,1];
  function multiply(a,b){
    const [x,y,z,w]=a,[i,j,k,r]=b;
    return M.quatNormalize([w*i+x*r+y*k-z*j,w*j-x*k+y*r+z*i,
      w*k+x*j-y*i+z*r,w*r-x*i-y*j-z*k]);
  }
  function inverse(q){const [x,y,z,w]=M.quatNormalize(q);return [-x,-y,-z,w];}
  function axis(axis,angle){
    const n=Math.hypot(...axis);if(!(n>0))throw Error('Invalid axis');
    const s=Math.sin(angle/2)/n;return [...axis.map(v=>v*s),Math.cos(angle/2)];
  }
  const rig=[
    {name:'torso',parent:null,offset:[0,0,0],tip:[0,0,.4]},
    {name:'neck',parent:'torso',offset:[0,0,.4],tip:[0,0,.12]},
    {name:'head',parent:'neck',offset:[0,0,.12],tip:[0,0,.2]},
    ...['L','R'].flatMap((side,i)=>{
      const x=i?.21:-.21;
      return [{name:'arm'+side,parent:'torso',offset:[x,0,.32],tip:[0,0,-.29]},
        {name:'forearm'+side,parent:'arm'+side,offset:[0,0,-.29],tip:[0,0,-.25]},
        {name:'hand'+side,parent:'forearm'+side,offset:[0,0,-.25],tip:[0,0,-.11]}];
    })
  ];
  function apply(base,layer,reference,mask,weight,reverse=false){
    const out={};
    for(const joint of rig){
      const n=joint.name, w=M.clamp(weight*(mask[n]??0),0,1);
      const delta=multiply(inverse(reference[n]||identity),layer[n]||identity);
      const weighted=M.quatSlerp(identity,delta,w);
      out[n]=reverse?multiply(weighted,base[n]||identity):multiply(base[n]||identity,weighted);
    }
    return out;
  }
  function forward(pose){
    const out={};
    for(const j of rig){
      const parent=out[j.parent], rotation=parent?multiply(parent.rotation,pose[j.name]||identity):M.quatNormalize(pose[j.name]||identity);
      const offset=parent?M.quatRotate(parent.rotation,j.offset):j.offset;
      const origin=parent?offset.map((v,i)=>v+parent.origin[i]):offset;
      const tip=M.quatRotate(rotation,j.tip).map((v,i)=>v+origin[i]);
      out[j.name]={origin,tip,rotation};
    }
    return out;
  }
  const X=a=>axis([1,0,0],a), Z=a=>axis([0,0,1],a);
  function example(t,aim){
    const base={torso:Z(.12*Math.sin(t*3)),neck:X(-.08),head:Z(.08*Math.sin(t*2)),
      armL:X(-.25*Math.sin(t*4)),armR:X(.25+.25*Math.sin(t*4)),
      forearmL:X(.22),forearmR:X(.22)};
    const reference={armR:X(.25),forearmR:X(.22)};
    const layer={torso:Z(aim*.25),neck:Z(aim*.3),head:Z(aim*.45),
      armR:multiply(X(.25),X(1.05)),forearmR:multiply(X(.22),X(.35))};
    const mask={torso:1,neck:1,head:1,armR:1,forearmR:1};
    return {base,layer,reference,mask};
  }
  return {identity,rig,multiply,inverse,axis,apply,forward,example};
});
