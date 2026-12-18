const fs=require('node:fs'),path=require('node:path');
const R=require('../../animation_study/rotation_inertia.js');
const cases=[],h=.001;
for(const rate of [3,7,18])for(const mode of ['hard','naive','exact']){
  for(const time of [.05,.1,.25,.5,1,1.5]){
    const s=R.sample(time,mode,rate);
    cases.push({rate,mode,time,q:s.q,omega:s.omega,
      axis:R.rotate(s.q,[1,0,0]),before:R.sample(time-h,mode,rate).q,
      after:R.sample(time+h,mode,rate).q});
  }
}
fs.writeFileSync(path.join(__dirname,'rotation_inertia_reference.json'),JSON.stringify({h,cases}));
