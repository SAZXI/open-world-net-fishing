const assert=require('node:assert/strict');
const P=require('./path_orientation.js');
const near=(a,b,e=1e-9)=>assert.ok(Math.abs(a-b)<e,a+' versus '+b);
for(const kind of ['knot','vertical']){
  for(const mode of ['fixed','transport','closed']){
    const {frames:f,length,correction}=P.frames(kind,mode,240);
    assert.ok(length>0);
    for(const {t,n,b} of f){
      for(const v of [t,n,b])near(P.norm(v),1);
      near(P.dot(t,n),0);near(P.dot(t,b),0);near(P.dot(n,b),0);
      near(P.dot(P.cross(t,n),b),1);
    }
    if(mode==='closed'){
      near(P.norm(P.sub(f[0].n,f.at(-1).n)),0);
      for(let i=1;i<f.length;i++){
        const previous=P.transport(f[i-1].n,f[i-1].t,f[i].t);
        const angle=P.signedAngle(previous,f[i].n,f[i].t);
        near(angle,correction*(f[i].distance-f[i-1].distance)/length);
      }
    }
    if(mode==='transport'){
      for(let i=1;i<f.length;i++){
        const expected=P.transport(f[i-1].n,f[i-1].t,f[i].t);
        near(P.norm(P.sub(expected,f[i].n)),0);
      }
      if(kind==='knot')assert.ok(Math.abs(correction)>1);
    }
  }
}
const a=[1,0,0],n=[0,0,1];
near(P.norm(P.sub(P.transport(n,a,[-1,0,0]),n)),0);
const coarse=P.frames('knot','transport',240),fine=P.frames('knot','transport',960);
assert.ok(Math.abs(coarse.correction-fine.correction)<.002);
assert.throws(()=>P.frames('unknown'));
assert.throws(()=>P.unit([0,0,0]));
console.log('Path orientation checks passed.');
