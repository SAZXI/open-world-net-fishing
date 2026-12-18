(function(root,factory){
  const api=factory(typeof module==='object'&&module.exports?require('./motion_math'):root.MotionMath);
  if(typeof module==='object'&&module.exports)module.exports=api;else root.RotationCodec=api;
})(globalThis,function(M){
  'use strict';
  function width(bits){if(!Number.isInteger(bits)||bits<4||bits>16)throw Error('Bits must be 4–16');}
  function encode(rotations,bits=12){
    width(bits);const stride=2+3*bits,bytes=new Uint8Array(Math.ceil(rotations.length*stride/8));
    let cursor=0;
    function write(value,n){for(let j=0;j<n;j++,cursor++)if((value>>>j)&1)bytes[cursor>>>3]|=1<<(cursor&7);}
    const limit=1/Math.sqrt(2),levels=(1<<bits)-1;
    for(const rotation of rotations){
      const q=M.quatNormalize(rotation);if(q.some(v=>!Number.isFinite(v)))throw Error('Invalid rotation');
      let largest=0;for(let i=1;i<4;i++)if(Math.abs(q[i])>Math.abs(q[largest]))largest=i;
      const sign=q[largest]<0?-1:1;write(largest,2);
      for(let i=0;i<4;i++)if(i!==largest){
        const value=Math.round(M.clamp((q[i]*sign+limit)/(2*limit),0,1)*levels);write(value,bits);
      }
    }
    return bytes;
  }
  function decode(bytes,count,bits=12){
    width(bits);if(!Number.isInteger(count)||count<0||bytes.length*8<count*(2+3*bits))throw Error('Truncated stream');
    let cursor=0;
    function read(n){let value=0;for(let j=0;j<n;j++,cursor++)value|=((bytes[cursor>>>3]>>(cursor&7))&1)<<j;return value;}
    const limit=1/Math.sqrt(2),levels=(1<<bits)-1,rotations=[];
    for(let k=0;k<count;k++){
      const largest=read(2),q=[0,0,0,0];let sum=0;
      for(let i=0;i<4;i++)if(i!==largest){q[i]=(read(bits)/levels*2-1)*limit;sum+=q[i]*q[i];}
      q[largest]=Math.sqrt(Math.max(0,1-sum));rotations.push(M.quatNormalize(q));
    }
    return rotations;
  }
  function error(a,b){
    a=M.quatNormalize(a);b=M.quatNormalize(b);
    const dot=Math.abs(a.reduce((s,v,i)=>s+v*b[i],0));
    return 2*Math.acos(M.clamp(dot,0,1));
  }
  return {encode,decode,error};
});
