// Convert the study reader's source-space FK into input for the Blender exercise.
const fs=require('node:fs'),path=require('node:path');
const study=path.resolve(__dirname,'../../animation_study');
const M=require(path.join(study,'asf_motion.js'));
const data=require(path.join(study,'cmu_07/walk_data.js')) || globalThis.CmuWalkData;
const {bones,frames,fps}=globalThis.CmuWalkData;
const zero={channels:Object.fromEntries(bones.map(b=>[b.name,Array(b.name==='root'?6:b.dof.length).fill(0)]))};
const rest=M.pose(bones,zero);
const samples=new Set([0,1,30,60,100,150,200,250,300,315]);
function encode(sequence){
  return sequence.map((f,i)=>{
    const p=M.pose(bones,f);
    return {root:p.root.start,rotations:bones.map(b=>p[b.name].rotation),
      ...(samples.has(i)?{check:bones.map(b=>[p[b.name].start,p[b.name].end])}:{})};
  });
}
const out={fps,bones:bones.map(b=>({name:b.name,parent:b.parent,start:rest[b.name].start,end:rest[b.name].end})),
  raw:encode(frames),filtered:encode(M.smoothFrames(frames,4))};
fs.writeFileSync(path.join(__dirname,'cmu_walk_reference.json'),JSON.stringify(out));
console.log('Wrote Blender FK reference for '+frames.length+' frames.');
