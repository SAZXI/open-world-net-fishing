const fs=require('node:fs'),path=require('node:path'),R=require('./root_motion_runtime.js'),F=require('./walk_foot_contacts.js');
const dir=path.join(__dirname,'../blender/animation_study');
const track=R.prepare(JSON.parse(fs.readFileSync(path.join(dir,'walk_root_track.json'),'utf8')));
const feet=JSON.parse(fs.readFileSync(path.join(dir,'walk_feet_samples.json'),'utf8'));
const summarize=study=>study.windows.map(({side,start,end,rawDrift,lockedDrift,unreachable})=>
  ({side,startFrame:start+1,endFrame:end+1,rawDrift,lockedDrift,unreachable}));
const report={fps:track.fps,threshold:.025,minFrames:5,wallY:-.5,radius:.18,
  free:summarize(F.analyze(track,feet,{wall:false})),
  blocked:summarize(F.analyze(track,feet,{wall:true,wallY:-.5})),
  limitations:'Toe height identifies candidate contacts. Horizontal toe locks use a two-link IK correction without blending or joint limits.'};
const hard=F.analyze(track,feet,{wallY:-.5});
const smooth=F.analyze(track,feet,{wallY:-.5,releaseFrames:12,kneeLimits:[5,150]});
report.releaseComparison={releaseFrames:12,kneeLimitsDegrees:[5,150],
  hardMaxReleaseJump:F.releaseJump(hard),smoothMaxReleaseJump:F.releaseJump(smooth),
  smooth:summarize(smooth)};
report.limitations='Toe height identifies candidate contacts. The optional release fades the ankle correction over 12 frames. Knee limits can leave residual contact error.';
fs.writeFileSync(path.join(dir,'walk_foot_contact_report.json'),JSON.stringify(report,null,2));
console.log('Foot contact report written.');
