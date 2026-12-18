const fs=require('node:fs'),path=require('node:path'),E=require('../../animation_study/euler_quaternion.js');
const cases=[];
for(const order of E.orders){
  for(let i=0;i<80;i++){
    const angles=[Math.sin(i*.73)*2.9,Math.cos(i*.37)*2.1,Math.sin(i*.19+.4)*2.8];
    cases.push({order,angles,q:E.quaternion(angles,order)});
  }
  for(const middle of [-90,90]){
    const pair=E.example('lock',order,middle,80);
    for(const angles of [pair.start,pair.end])cases.push({order,angles,q:E.quaternion(angles,order)});
  }
}
fs.writeFileSync(path.join(__dirname,'euler_reference.json'),JSON.stringify(cases));
console.log('Wrote '+cases.length+' Euler reference cases.');
