const fs=require('node:fs');
const path=require('node:path');
const C=require('./cloth_sim');
const cache=C.bake({wind:3,iterations:8,collision:true},3,30);
cache.frames=cache.frames.map(frame=>frame.map(p=>p.map(x=>Number(x.toFixed(7)))));
const out=path.resolve(__dirname,'../blender/animation_study/cloth_cache.json');
fs.writeFileSync(out,JSON.stringify(cache));
console.log('Baked',cache.frames.length,'frames to',out);
