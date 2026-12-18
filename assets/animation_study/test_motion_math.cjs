const assert = require('node:assert/strict');
const M = require('./motion_math.js');
const near = (a,b) => assert.ok(Math.abs(a-b)<1e-8, `${a} != ${b}`);
for (const mode of ['linear','smooth','hold']) {
  near(M.ease(0,mode),0); near(M.ease(1,mode),1);
  let previous=0;
  for(let i=0;i<=100;i++){const x=M.ease(i/100,mode);assert.ok(x>=previous);previous=x}
}
for (const bend of [-1,1]) for (const [x,y] of [[1,1],[2,0],[0,1],[0,-1],[-1,1]]) {
  const s=M.twoBone(x,y,1,1,bend);
  assert.ok(s.reachable);
  near(Math.hypot(...s.joint),1);
  near(Math.hypot(s.end[0]-s.joint[0],s.end[1]-s.joint[1]),1);
  near(s.end[0],x); near(s.end[1],y);
}
assert.equal(M.twoBone(4,0,1,1,1).reachable,false);
assert.equal(M.twoBone(.1,0,2,1,1).reachable,false);
assert.throws(()=>M.twoBone(1,1,0,1,1));
for(let i=0;i<100;i++){
  const t=i/100;
  near(M.wave(t,2,.7,1),M.wave(t+1,2,.7,1));
  near(M.bounce(t).height,M.bounce(t+1).height);
  assert.ok(M.bounce(t).squash>=.65 && M.bounce(t).squash<=1);
}
for(let i=0;i<=100;i++){
  const t=i/100;
  near(M.bezierTime(t,.2,.2,.8,.8),t);
  near(M.bezierTime(t,0,0,1,1),t);
}
assert.ok(M.bezierTime(.7,.3,1.5,.7,1.5)>1);
assert.throws(()=>M.bezierTime(.5,-1,0,1,1));
for(const damping of [0,1.2,4,8]){
  const start=M.springExact(0,1,.3,1,4,damping);
  near(start.x,1);near(start.v,.3);
  const a=M.springExact(.7,1,.3,1,4,damping);
  const b=M.springExact(.2,a.x,a.v,1,4,damping);
  const direct=M.springExact(.9,1,.3,1,4,damping);
  near(b.x,direct.x);near(b.v,direct.v);
  const h=1e-5, left=M.springExact(.7-h,1,.3,1,4,damping),right=M.springExact(.7+h,1,.3,1,4,damping);
  assert.ok(Math.abs((right.x-left.x)/(2*h)-a.v)<1e-7);
}
for(const method of ['explicit','semi']){
  let s={x:1,v:0};
  for(let i=0;i<1000;i++)s=M.springStep(s,.001,1,4,1.2,method);
  const exact=M.springExact(1,1,0,1,4,1.2);
  assert.ok(Math.abs(s.x-exact.x)<.001);
}
const mapped=M.retargetAngles([.8,-.3],[.2,-.5],[1,.4]);
near(mapped[0],1.6);near(mapped[1],.6);
const chain=M.forwardChain([2,1],[0,Math.PI/2]);
near(chain[2][0],2);near(chain[2][1],1);
assert.throws(()=>M.retargetAngles([0],[0],[]));
assert.deepEqual([0,.99,1,2,3.99,4,-.1].map(t=>M.spriteFrame(t,[1,2,1])),[0,0,1,1,2,0,2]);
assert.throws(()=>M.spriteFrame(0,[0]));
const identity=[0,0,0,1], halfTurn=[0,0,1,0];
const rotated=M.quatRotate(M.quatSlerp(identity,halfTurn,.5),[1,0,0]);
near(rotated[0],0);near(rotated[1],1);near(rotated[2],0);
const same=M.quatSlerp(identity,[0,0,0,-1],.3);
near(same[3],1);
assert.throws(()=>M.quatNormalize([0,0,0,0]));
const path=[[0,0],[2,4],[5,-1],[10,0]],table=M.arcLengthTable(path,1000);
assert.deepEqual(M.catmullRom(path,0),path[0]);
assert.deepEqual(M.catmullRom(path,1),path[3]);
near(M.distanceParameter(table,0),0);near(M.distanceParameter(table,1),1);
const samples=Array.from({length:101},(_,i)=>M.catmullRom(path,M.distanceParameter(table,i/100)));
const distances=samples.slice(1).map((p,i)=>Math.hypot(p[0]-samples[i][0],p[1]-samples[i][1]));
assert.ok(Math.max(...distances)-Math.min(...distances)<.002);
for(const travel of [.3,.8,1.2]){
  for(let i=0;i<=100;i++){
    const t=i/100, p=M.footContact(t,travel);
    assert.ok(p.reachable);
    near(p.planted[1][0],0);near(p.planted[1][1],0);
    near(p.sliding[1][0],travel*t);near(p.sliding[1][1],0);
  }
}
const changes=[{at:0,state:0},{at:.25,state:1},{at:.5,state:2}];
assert.deepEqual(M.blendSequence(0,changes,.5,3),[1,0,0]);
assert.deepEqual(M.blendSequence(.5,changes,.5,3),[.5,.5,0]);
for(let i=0;i<=100;i++){
  const w=M.blendSequence(i/100,changes,.5,3);
  near(w.reduce((a,b)=>a+b,0),1);assert.ok(w.every(x=>x>=0 && x<=1));
}
const markers=[{time:0,name:'start'},{time:.25,name:'step'}];
assert.deepEqual(M.markerCrossings(0,1.25,1,markers).map(x=>x.at),[.25,1,1.25]);
assert.deepEqual(M.markerCrossings(1.25,0,1,markers).map(x=>x.at),[1,.25,0]);
assert.deepEqual(M.markerCrossings(-.5,.25,1,markers).map(x=>x.at),[0,.25]);
assert.deepEqual(M.markerCrossings(.25,.25,1,markers),[]);
assert.throws(()=>M.markerCrossings(0,1,1,[{time:1,name:'end'}]));
const candidates=[{clip:'walk',features:[0,0]},{clip:'run',features:[1,1]}];
assert.equal(M.nearestPose([1,1],candidates,[1,1],[1,1],'walk',0).pose.clip,'run');
assert.equal(M.nearestPose([1,1],candidates,[1,1],[1,1],'walk',3).pose.clip,'walk');
assert.throws(()=>M.nearestPose([1],candidates,[0],[1],'walk'));
for(let i=0;i<=100;i++){
  const match=M.locomotionStudy(i/100,2);
  assert.ok(Number.isFinite(match.cost) && match.pose);
}
const original=M.compressionStudy();
for(const [pt,rt] of [[.002,.005],[.02,.04],[.052,.105]]){
  const reduced=M.reduceTrack(original,pt,rt,[30]);
  assert.ok(reduced.length<=original.length && reduced.includes(original[30]));
  if(pt>=.02) assert.ok(reduced.length<original.length);
  for(const key of original){
    const e=M.poseError(key,M.sampleTrack(reduced,key.time));
    assert.ok(e.position<=pt+1e-8 && e.rotation<=rt+1e-8,JSON.stringify(e));
  }
}
assert.throws(()=>M.reduceTrack(original,0,.1));
assert.deepEqual(M.lowPass([2,2,2],1/60,.1),[2,2,2]);
assert.deepEqual(M.centeredAverage([1,2,3],1),[1.5,2,2.5]);
const filtered=M.mocapStudy(3);
const rms=(a,b)=>Math.sqrt(a.slice(8,-8).reduce((s,x,i)=>s+(x-b[i+8])**2,0)/(a.length-16));
assert.ok(rms(filtered.offline,filtered.clean)<rms(filtered.raw,filtered.clean));
assert.throws(()=>M.lowPass([1],0,1));
console.log('Motion math checks passed');
