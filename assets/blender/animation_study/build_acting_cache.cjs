const fs=require('node:fs'),path=require('node:path');
const A=require('../../animation_study/acting_choices.js');
const fps=24,frames=Math.round(A.duration*fps)+1;
const data={fps,release:A.release};
for(const variant of ['eager','reluctant'])data[variant]=Array.from({length:frames},(_,i)=>A.sample(variant,i/fps));
fs.writeFileSync(path.join(__dirname,'acting_choices_cache.json'),JSON.stringify(data));
console.log('Exported '+frames+' frames per performance.');
