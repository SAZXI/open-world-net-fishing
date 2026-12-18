const assert=require('node:assert/strict'),S=require('./sole_contact.js'),C=require('./blend_contact.js');
const near=(a,b,t=1e-8)=>assert.ok(Math.abs(a-b)<t,a+' != '+b);
const dist=(a,b)=>Math.hypot(...a.map((v,i)=>v-b[i]));
const stance=.62;
for(const p of [0,.22*stance,.70*stance,stance,1]){
  const a=S.roll(p-1e-8,stance).angle,b=S.roll(p+1e-8,stance).angle;
  near(a,b,1e-6);
}
near(S.roll(0,stance).angle,-20*Math.PI/180);
near(S.roll(stance,stance).angle,35*Math.PI/180);
near(S.roll(.4,stance,true).angle,0);
const frames=S.bake([.4,1],{moving:true}),again=S.bake([.4,1],{moving:false});
assert.equal(frames.length,721);
let n=0,ankleError=0,correctedError=0,minAnkle=0;
for(let i=0;i<frames.length;i++)for(let k=0;k<2;k++){
  const l=frames[i].legs[k],other=again[i].legs[k];
  near(dist(l.corrected.foot,other.corrected.foot),0);
  for(const kind of ['raw','ankle','corrected']){
    const p=l[kind];
    near(dist(p.hip,p.knee),.48);near(dist(p.knee,p.foot),.48);
    assert.ok(p.foot.every(Number.isFinite));
  }
  if(l.weight===1&&l.stance&&l.corrected.reachable){
    const pivot=l.part==='toe'?S.toe:S.heel;
    n++;ankleError+=dist(S.solePoint(l,'ankle',pivot),l.anchor);
    correctedError+=dist(S.solePoint(l,'corrected',pivot),l.anchor);
    minAnkle=Math.min(minAnkle,...[S.heel,S.toe].map(p=>S.solePoint(l,'ankle',p)[1]));
    for(const p of [S.heel,S.toe])assert.ok(S.solePoint(l,'corrected',p)[1]>=-1e-8);
  }
}
assert.ok(n>100&&ankleError/n>.01&&correctedError/n<1e-8&&minAnkle<-.05);
const p=[.1,.07,.2],d=C.deck(1,true);
near(dist(C.local(C.world(p,d),d),p),0);
assert.throws(()=>S.bake([0,1],{blendTime:0}));
console.log('Sole checks passed. Mean pivot error '+(ankleError/n).toFixed(4)+' m ankle-only, '+(correctedError/n).toExponential(2)+' m pivot lock.');
