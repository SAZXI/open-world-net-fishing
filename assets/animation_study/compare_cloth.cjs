const C=require('./cloth_sim');
const a=C.bake({dt:1/120},1),b=C.bake({dt:1/240},1);
let sum=0,n=0;
for(let f=0;f<a.frames.length;f++)for(let i=0;i<a.frames[f].length;i++)for(let j=0;j<3;j++){
  sum+=(a.frames[f][i][j]-b.frames[f][i][j])**2;n++;
}
console.log('120 vs 240 Hz position RMS per coordinate:',Math.sqrt(sum/n).toFixed(6));
for(const iterations of [2,8,16]){
  const cache=C.bake({iterations},1);
  console.log('Iterations',iterations,'maximum strain',Math.max(...cache.stats.map(s=>s.stretch)).toFixed(4),
    'maximum surface penetration',Math.max(...cache.stats.map(s=>s.surfacePenetration)).toFixed(6));
}
