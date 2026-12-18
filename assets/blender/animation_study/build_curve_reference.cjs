const fs=require('node:fs'),path=require('node:path');
const C=require('../../animation_study/curve_editor.js');
const variants=[
  {name:'Free handles',mode:'bezier',keys:C.preset('overshoot')},
  {name:'Clamped shape',mode:'bezier',keys:C.preset('clamped')},
  {name:'Linear',mode:'linear',keys:C.preset('clamped')},
  {name:'Constant',mode:'constant',keys:C.preset('clamped')}
].map(v=>({...v,checks:Array.from({length:433},(_,i)=>{
  const t=i/240;
  return {t,value:C.sample(v.keys,t,v.mode).value};
})}));
fs.writeFileSync(path.join(__dirname,'curve_reference.json'),JSON.stringify({fps:24,variants}));
console.log('Wrote curve references.');
