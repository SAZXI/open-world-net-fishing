const fs=require('node:fs'),path=require('node:path');
const R=require('./root_motion_runtime.js'),F=require('./walk_foot_contacts.js');
const dir=path.join(__dirname,'../blender/animation_study');
const raw=JSON.parse(fs.readFileSync(path.join(dir,'walk_root_track.json'),'utf8'));
const feet=JSON.parse(fs.readFileSync(path.join(dir,'walk_feet_samples.json'),'utf8'));
// A margin accommodates interpolation between the sampled keys.
const track=R.prepare(raw),study=F.analyze(track,feet,{wallY:-.5,releaseFrames:12,kneeLimits:[8,147],continuousPole:true});
const frames=study.frames.map((f,i)=>{
  const root=study.simulation.frames[i],correction=R.compose(root.pose,R.inverse(root.desired));
  const legs={};
  for(const side of ['l','r']){
    const p=f[side];
    legs[side]=(p.contact||p.recovering||p.limited)?{hip:p.hip,knee:p.lockedKnee,ankle:p.lockedAnkle,
      toe:p.lockedToe,contact:p.contact,recovering:!!p.recovering}:null;
  }
  return {frame:i+1,correction,legs};
});
fs.writeFileSync(path.join(dir,'walk_ik_bake.json'),JSON.stringify({
  fps:track.fps,requestedKneeLimits:[5,150],solverKneeLimits:[8,147],frames}));
console.log('Exported IK frames',frames.length);
