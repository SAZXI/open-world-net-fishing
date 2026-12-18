const assert=require('node:assert/strict');
const A=require('./alpha_composite.js');
const near=(a,b,e=1e-9)=>assert.ok(Math.abs(a-b)<e,a+' vs '+b);
const vec=(a,b)=>a.forEach((v,i)=>near(v,b[i]));
near(A.linear(.5),.21404114048223255);
near(A.srgb(.5),.7353569830524495);
for(let i=0;i<=1000;i++)near(A.srgb(A.linear(i/1000)),i/1000);
const red=[1,0,0,1],hiddenBlue=[0,0,1,0],hiddenWhite=[1,1,1,0];
function filtered(mode,hidden){
  return A.sample(A.prepare([red,hidden],mode),2,1,.5,0);
}
vec(A.composite(filtered('straight',hiddenBlue),[0,0,0],'straight'),[.25,0,.25]);
vec(A.composite(filtered('encoded',hiddenBlue),[0,0,0],'encoded'),[.5,0,0]);
vec(A.composite(filtered('linear',hiddenBlue),[0,0,0],'linear'),[A.srgb(.5),0,0]);
for(const mode of ['encoded','linear'])
  vec(filtered(mode,hiddenBlue),filtered(mode,hiddenWhite));
vec(A.over([.5,0,0,.5],[0,0,.5,.5]),[.5,0,.25,.75]);
let seed=13;
function rand(){seed=(seed*16807)%2147483647;return (seed-1)/2147483646;}
function pixel(){const a=rand();return [rand()*a,rand()*a,rand()*a,a];}
for(let i=0;i<500;i++){
  const a=pixel(),b=pixel(),c=pixel();
  vec(A.over(A.over(a,b),c),A.over(a,A.over(b,c)));
}
vec(A.composite([.5,0,0,.5],[0,0,0],'encoded',0),[0,0,0]);
console.log('Linear light, alpha filtering and source-over checks passed.');
