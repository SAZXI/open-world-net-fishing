const assert=require("node:assert/strict");
const fs=require("node:fs");
const path=require("node:path");
const zlib=require("node:zlib");
const root=path.resolve(__dirname,"../../assets/blender/vfx_study");
function readStudyPng(file) {
  const png=fs.readFileSync(file);
  assert.equal(png.readUInt32BE(16),512);
  assert.equal(png.readUInt32BE(20),512);
  assert.equal(png[24],8);assert.equal(png[25],6);
  const chunks=[];
  for(let i=8;i<png.length;) {
    const size=png.readUInt32BE(i),type=png.toString("ascii",i+4,i+8);
    if(type==="IDAT") chunks.push(png.subarray(i+8,i+8+size));
    i+=size+12;
  }
  const raw=zlib.inflateSync(Buffer.concat(chunks));
  for(let y=0;y<512;y++) assert.equal(raw[y*(512*4+1)],0);
  return (x,y)=>raw[y*(512*4+1)+1+x*4+3];
}
for(const kind of ["burst","smoke","fire"]) {
  const alpha=readStudyPng(path.join(root,kind+"_flipbook.png"));
  let visible=0;
  for(let y=0;y<512;y++) for(let x=0;x<512;x++) {
    const a=alpha(x,y),lx=x%128,ly=y%128;
    if(lx===0 || lx===127 || ly===0 || ly===127) assert.equal(a,0,"Frame gutter");
    if(a>0) visible++;
    if(kind==="burst" && x>=384 && y>=384) assert.equal(a,0,"Final burst frame");
  }
  assert.ok(visible>0);
}
console.log("Flipbook dimensions, alpha gutters and final burst frame passed");
