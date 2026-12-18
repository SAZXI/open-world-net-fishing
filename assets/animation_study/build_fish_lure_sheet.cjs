const fs=require('node:fs'),path=require('node:path'),M=require('./fish_lure_performance.js');
fs.writeFileSync(path.join(__dirname,'fish_lure_pose_sheet.svg'),M.sheet()+'\n');
fs.writeFileSync(path.join(__dirname,'fish_lure_revised.svg'),
  M.animatedSvg(M.schedules.revised,'Longer recognition and anticipation, followed by a brief turn.')+'\n');
console.log('Wrote the pose sheet and revised animation.');
