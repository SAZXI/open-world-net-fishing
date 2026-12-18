const fs=require('node:fs'),path=require('node:path');
const track=JSON.parse(fs.readFileSync(path.join(__dirname,'../blender/animation_study/walk_root_track.json'),'utf8'));
fs.writeFileSync(path.join(__dirname,'walk_root_track.js'),'globalThis.WalkRootTrack = '+JSON.stringify(track)+';\n');
const feet=JSON.parse(fs.readFileSync(path.join(__dirname,'../blender/animation_study/walk_feet_samples.json'),'utf8'));
fs.writeFileSync(path.join(__dirname,'walk_feet_samples.js'),'globalThis.WalkFeetSamples = '+JSON.stringify(feet)+';\n');
console.log('Root track samples',track.samples.length);
