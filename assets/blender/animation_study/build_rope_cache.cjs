const fs=require('node:fs'),path=require('node:path');
const R=require('../../animation_study/rope.js');
const reference=R.bake(),selected=R.bake({substeps:1,iterations:2});
const sample=frames=>frames.filter((_,i)=>i%2===0).map(f=>({points:f.points,maxStretch:f.maxStretch,tension:f.tension}));
const out={fps:30,reference:sample(reference),selected:sample(selected),obstacle:R.obstacle};
fs.writeFileSync(path.join(__dirname,'rope_study_cache.json'),JSON.stringify(out));
console.log('Wrote '+out.reference.length+' samples per rope.');
