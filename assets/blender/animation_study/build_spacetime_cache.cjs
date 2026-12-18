const fs=require('node:fs'),path=require('node:path');
const M=require('../../animation_study/spacetime_edit.js');
const cases={};
for(const moving of [false,true]){
  const unconstrained=M.study(43,55,moving,1e-4,false);
  const constrained=M.study(43,55,moving,1e-4,true);
  cases[moving?'moving':'fixed']={
    hip:constrained.hip,first:constrained.first,last:constrained.last,targets:constrained.targets,
    original:constrained.original.map((x,i)=>[x,constrained.vertical.original[i]]),
    smooth:unconstrained.smooth.map((x,i)=>[x,unconstrained.vertical.smooth[i]]),
    ground:constrained.smooth.map((x,i)=>[x,constrained.vertical.smooth[i]])
  };
}
fs.writeFileSync(path.join(__dirname,'spacetime_leg_cache.json'),JSON.stringify({fps:30,cases},null,2));
