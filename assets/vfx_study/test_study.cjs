const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const path = require("node:path");
const motion = require("./study.js");

assert.equal(motion.progressStudy(-1, 0, 1), 0);
assert.equal(motion.progressStudy(2, 0, 1), 1);
assert.equal(motion.easeStudy(.5, "ease"), .875);
assert.equal(motion.easeStudy(.5, "linear"), .5);
for (let i = 0; i < 150; i++) {
  for (let t = 0; t <= 1.6; t += .01) {
    const d = motion.dropletStudy(i, t);
    assert.ok(Number.isFinite(d.x) && Number.isFinite(d.height));
    assert.ok(d.opacity >= 0 && d.opacity <= 1);
  }
  assert.equal(motion.dropletStudy(i, 1.6).alive, false);
}

// Exercise browser control wiring with a canvas stub.
const ids = ["stage", "stats", "replay", "play", "compare", "curve", "count",
  "countValue", "time", "timeValue", "speed", "rings", "crown", "drops", "background"];
const elements = Object.fromEntries(ids.map(id => [id, {
  value: "", checked: true, textContent: "", addEventListener() {}
}]));
Object.assign(elements.curve, { value: "ease" });
Object.assign(elements.count, { value: "24" });
Object.assign(elements.speed, { value: "1" });
Object.assign(elements.background, { value: "day" });
const ctx = new Proxy({}, {
  get(target, key) {
    if (key === "createLinearGradient") return () => ({ addColorStop() {} });
    return target[key] || (() => {});
  }
});
elements.stage.getContext = () => ctx;
let frame;
const sandbox = {
  document: { getElementById: id => elements[id], querySelectorAll: () => [] },
  window: { matchMedia: () => ({ matches: true }) },
  requestAnimationFrame: fn => { frame = fn; }
};
vm.runInNewContext(fs.readFileSync(path.join(__dirname, "study.js"), "utf8"), sandbox);
frame(0);
assert.equal(elements.play.textContent, "Play");
elements.time.value = ".15";
elements.time.oninput();
assert.match(elements.stats.textContent, /Visible droplets: [1-9]/);
elements.replay.onclick();
frame(16);
assert.equal(elements.play.textContent, "Pause");
elements.play.onclick();
frame(32);
assert.equal(elements.play.textContent, "Play");
elements.compare.onclick();
assert.equal(elements.time.value, 0);
console.log("Motion and control checks passed");

const families = require("./families.js");
for (const kind of ["smoke", "fire", "rain", "magic"]) {
  for (let i = 0; i < 100; i++) {
    for (let age = 0; age <= 2; age += .05) {
      const p = families.sampleFamily(kind, i, age, 2, .5, families.hashFamily);
      assert.ok(Number.isFinite(p.x) && Number.isFinite(p.y));
      assert.ok(p.size > 0 && p.alpha >= 0 && p.alpha <= 1);
    }
  }
}
const familyIds = ["scene","stats","play","reset","family","rate","life","size","wind",
  "blend","bg","rateOut","lifeOut","sizeOut","windOut"];
const familyElements = Object.fromEntries(familyIds.map(id => [id,{value:"",textContent:""}]));
for (const [id,value] of Object.entries({family:"smoke",rate:"60",life:"1.6",size:"1",
  wind:".2",blend:"normal",bg:"dark"})) familyElements[id].value = value;
familyElements.scene.getContext = () => new Proxy({}, {
  get(target,key) {
    if (key === "createRadialGradient") return () => ({addColorStop(){}});
    return target[key] || (() => {});
  }
});
let familyFrame;
vm.runInNewContext(fs.readFileSync(path.join(__dirname,"families.js"),"utf8"), {
  document: { getElementById: id => familyElements[id] },
  window: { matchMedia: () => ({matches:true}) },
  requestAnimationFrame: fn => { familyFrame = fn; }
});
for (const kind of ["smoke","fire","rain","magic"]) {
  familyElements.family.value = kind;
  familyFrame(0);
  assert.match(familyElements.stats.textContent, /Live samples 9[56]/);
}
familyElements.play.onclick();
familyFrame(16);
assert.equal(familyElements.play.textContent,"Pause");
familyElements.reset.onclick();
assert.equal(familyElements.family.value,"smoke");
console.log("Family motion and control checks passed");

const comp = require("./compositing.js");
assert.equal(comp.keyComp([.05,.8,.1],.12,.24),0);
assert.equal(comp.keyComp([.8,.3,.1],.12,.24),1);
for (let i=0;i<=100;i++) {
  const x=i/100;
  assert.ok(Math.abs(comp.toDisplayComp(comp.toLinearComp(x))-x)<1e-6);
  const plate=comp.plateComp(x,.5);
  const alpha=comp.keyComp(plate,.12,.24);
  assert.ok(alpha>=0 && alpha<=1);
}
const linearMid=comp.overComp([1,1,1],[0,0,0],.5,true)[0];
assert.ok(linearMid>.73 && linearMid<.74);
assert.equal(comp.overComp([1,1,1],[0,0,0],.5,false)[0],.5);
console.log("Compositing checks passed");

const { FluidStudy } = require("./fluid.js");
const fluid = new FluidStudy(32);
for (let y=1;y<=32;y++) for (let x=1;x<=32;x++) {
  const i=fluid.ix(x,y);
  fluid.u[i]=Math.sin(x*.4)*Math.cos(y*.2);
  fluid.v[i]=Math.cos(x*.3)*Math.sin(y*.4);
}
const before=fluid.divergence();
fluid.project(fluid.u,fluid.v,100);
assert.ok(fluid.divergence()<before, "Projection should reduce divergence");
for(let step=0;step<60;step++) {
  fluid.inject(16,29,.02,-.05,.1);
  fluid.step(1/60);
}
assert.ok(fluid.d.every(Number.isFinite));
assert.ok(fluid.u.every(Number.isFinite) && fluid.v.every(Number.isFinite));
assert.ok(fluid.d.some(v=>v>0));
console.log("Fluid projection and stability checks passed",before.toFixed(3),fluid.divergence().toFixed(3));

const shader=require("./shader.js");
for(let i=0;i<100;i++) {
  const u=i*.037-1.3,v=i*.061-.8;
  for(const fn of [shader.noiseShader.bind(null),shader.fbmShader]) {
    const args=fn.length===3?[4]:[];
    const a=fn(u,v,...args),b=fn(u+1,v-1,...args);
    assert.ok(a>=0 && a<=1 && Math.abs(a-b)<1e-8,"Noise must tile");
  }
  assert.ok(Math.abs(shader.cellShader(u,v,.7)-shader.cellShader(u+1,v-1,.7))<1e-8);
  for(const mode of ["noise","dissolve","caustics","ring","flow"]) {
    const values=shader.shadeStudy(mode,u,v,.7,.5,.08,.25);
    assert.ok(values.every(x=>Number.isFinite(x) && x>=0 && x<=1));
  }
}
console.log("Shader range and tiling checks passed");

const track=require("./matchmove.js");
const scene=track.makeTrack(0,false);
const pose=track.fitTrack(scene.points,scene.observed,420);
assert.ok(track.errorTrack(scene.points,scene.observed,pose,420)<1e-5);
assert.ok(pose.every((v,i)=>Math.abs(v-scene.pose[i])<1e-5));
const wrong=track.fitTrack(scene.points,scene.observed,300);
assert.ok(track.errorTrack(scene.points,scene.observed,wrong,300)>1);
const flat=track.makeTrack(0,true),flatPose=track.fitTrack(flat.points,flat.observed,300);
assert.ok(track.errorTrack(flat.points,flat.observed,flatPose,300)<1);
console.log("Camera pose and reprojection checks passed");

const shutter=require("./shutter.js");
const times=shutter.shutterTimes(1,24,180,16);
assert.ok(Math.abs(times.reduce((a,b)=>a+b,0)/16-1)<1e-10);
assert.equal(shutter.shutterTimes(1,24,0,4).every(t=>t===1),true);
const turn=shutter.angleStudy(1/24,480);
assert.ok(Math.abs(turn/(2*Math.PI/3)-1)<1e-10,"Three-blade alias");
for(let i=0;i<100;i++) assert.equal(shutter.frameTimeStudy(i/29,29),i/29);
console.log("Shutter sampling and temporal alias checks passed");

const pt=require("./pathtrace.js");
for(const direct of [false,true]) for(let y=0;y<12;y++) for(let x=0;x<16;x++) {
  const sample=()=>pt.pixelPT(x,y,16,12,pt.randomPT(42+x+y*16),5,direct);
  const a=sample(),b=sample();
  assert.deepEqual(a,b);
  assert.ok(a.every(v=>Number.isFinite(v) && v>=0));
  assert.ok(a.map(pt.displayPT).every(v=>v>=0 && v<=1));
}
console.log("Light transport determinism and range checks passed");

const volume=require("./volume.js");
for(const sigma of [0,.1,1,3]) for(const steps of [8,32,64]) {
  const result=volume.integrateVolume(0,0,{sigma,steps,homogeneous:true,light:0});
  assert.ok(Math.abs(result.trans-Math.exp(-4*sigma))<1e-12);
  assert.ok(result.rgb.every(v=>Number.isFinite(v)&&v>=0));
}
for(const g of [-.8,0,.8]) {
  let integral=0;
  for(let i=0;i<10000;i++) integral+=volume.phaseHG(g,-1+(i+.5)*2/10000)*4*Math.PI/10000;
  assert.ok(Math.abs(integral-1)<1e-5,"Phase function normalization");
}
console.log("Volume transmittance and phase normalization checks passed");
