const fs=require('node:fs');
const path=require('node:path');
const M=require('./asf_motion.js');
const dir=path.join(__dirname,'cmu_07');
const bones=M.parseSkeleton(fs.readFileSync(path.join(dir,'07.asf'),'utf8'));
const frames=M.parseMotion(fs.readFileSync(path.join(dir,'07_01.amc'),'utf8'),bones);
const data={source:'CMU Graphics Lab Motion Capture Database, subject 07, trial 01',fps:120,bones,frames};
fs.writeFileSync(path.join(dir,'walk_data.js'),'globalThis.CmuWalkData='+JSON.stringify(data)+';\n');
console.log('Built '+bones.length+' bones and '+frames.length+' frames.');
