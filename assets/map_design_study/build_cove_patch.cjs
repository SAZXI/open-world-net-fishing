// Editable study mesh in Y-up coordinates, with dimensions in study studs.
// This generates files only. It never connects to Studio.
const fs = require('node:fs');
const path = require('node:path');
const nx=20, nz=15, step=8;
const vertices=[], faces=[];
const palette={Sand:[194,166,111],WetSand:[151,127,85],Grass:[100,139,82],Rock:[103,111,112]};
for(let j=0;j<=nz;j++) for(let i=0;i<=nx;i++) {
  // Small horizontal offsets break up the regular interior grid.
  const edge=i===0||j===0||i===nx||j===nz;
  const x=(i-nx/2)*step+(edge?0:Math.sin(i*13+j*7)*1.5);
  const z=(j-nz/2)*step+(edge?0:Math.cos(i*5-j*11)*1.5);
  const u=x/75,v=z/58;
  const shore=1-u*u-v*v + .18*Math.sin(x*.07+z*.04);
  const cove=2.8*Math.exp(-((u+.18)**2*5+(v+.82)**2*13));
  const ridge=3.5*Math.exp(-((u+.48)**2*5+(v-.15)**2*4));
  let y=shore*12-cove*4+ridge;
  y=Math.max(-14,Math.min(11,y));
  vertices.push([x,y,z]);
}
const idx=(i,j)=>j*(nx+1)+i;
function add(a,b,c) {
  const A=vertices[a],B=vertices[b],C=vertices[c];
  const u=B.map((v,i)=>v-A[i]),v=C.map((n,i)=>n-A[i]);
  const n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]];
  const len=Math.hypot(...n), up=n[1]/len, y=(A[1]+B[1]+C[1])/3;
  const mat=up<.83&&y>2?'Rock':y<0?'WetSand':y<2.8?'Sand':'Grass';
  faces.push({a,b,c,n:n.map(k=>k/len),mat});
}
for(let j=0;j<nz;j++) for(let i=0;i<nx;i++) {
  const a=idx(i,j),b=idx(i+1,j),c=idx(i,j+1),d=idx(i+1,j+1);
  if((i+j)%2) {add(a,c,b);add(b,c,d);} else {add(a,c,d);add(a,d,b);}
}
let obj='# Cove study, Y up, open terrain surface\nmtllib cove-patch.mtl\n';
obj+=vertices.map(v=>'v '+v.map(n=>n.toFixed(3)).join(' ')).join('\n')+'\n';
let last='';
for(const f of faces) {
  if(f.mat!==last) {obj+='usemtl '+f.mat+'\n';last=f.mat;}
  obj+='f '+[f.a+1,f.b+1,f.c+1].join(' ')+'\n';
}
let mtl=Object.entries(palette).map(([name,rgb])=>'newmtl '+name+'\nKd '+rgb.map(v=>(v/255).toFixed(4)).join(' ')+'\n').join('\n');
fs.writeFileSync(path.join(__dirname,'cove-patch.obj'),obj);
fs.writeFileSync(path.join(__dirname,'cove-patch.mtl'),mtl);
// Orthographic preview, with flat lighting derived from each triangle normal.
const project=([x,y,z])=>[450+(x-z)*2.3,240+(x+z)*1.05-y*5.5];
let svg='<svg xmlns="http://www.w3.org/2000/svg" width="900" height="460" viewBox="0 0 900 460"><rect width="900" height="460" fill="#102735"/><g font-family="Arial" fill="#eaf6f4"><text x="25" y="32" font-size="22">Cove patch | mesh preview</text><text x="25" y="55" font-size="14">600 triangles • flat shading • waterline at Y = 0</text></g>';
const depth=f=>[f.a,f.b,f.c].reduce((sum,k)=>sum+vertices[k][0]+vertices[k][2],0)/3;
for(const f of [...faces].sort((a,b)=>depth(a)-depth(b))) {
  const light=Math.max(.48,Math.min(1.2,.62+f.n[1]*.3-f.n[0]*.22-f.n[2]*.12));
  const color='rgb('+palette[f.mat].map(n=>Math.min(255,Math.round(n*light))).join(',')+')';
  const p=[f.a,f.b,f.c].map(k=>project(vertices[k]).map(v=>v.toFixed(1)).join(',')).join(' ');
  svg+='<polygon points="'+p+'" fill="'+color+'" stroke="'+color+'" stroke-width=".5"/>';
}
svg+='<text x="25" y="438" font-family="Arial" font-size="14" fill="#eaf6f4">Open terrain surface • no water or collision included</text></svg>';
fs.writeFileSync(path.join(__dirname,'cove-patch-preview.svg'),svg);
