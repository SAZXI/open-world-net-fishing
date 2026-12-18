// Render the CPU shader study to a portable PNG contact sheet.
const fs=require("node:fs");
const path=require("node:path");
const zlib=require("node:zlib");
const {shadeStudy}=require("./shader.js");
const w=960,h=480,raw=Buffer.alloc((w*4+1)*h);
const panels=[
  ["noise",.25],["dissolve",.25],["caustics",0],
  ["ring",.25],["flow",.25],["caustics",.7]
];
for(let y=0;y<h;y++) for(let x=0;x<w;x++) {
  const panel=Math.floor(x/320)+3*Math.floor(y/240);
  const [mode,warp]=panels[panel];
  const u=(x%320)/320*2,v=(y%240)/240*2;
  const [value,edge]=shadeStudy(mode,u,v,1,.5,.08,warp);
  let rgb;
  if(mode==="dissolve") rgb=[20+value*55+edge*180,35+value*100+edge*85,48+value*140];
  else if(mode==="caustics" || mode==="ring") rgb=[16+value*100,55+value*170,76+value*170];
  else rgb=[value*255,value*255,value*255];
  const i=y*(w*4+1)+1+x*4;
  for(let c=0;c<3;c++) raw[i+c]=Math.round(Math.max(0,Math.min(255,rgb[c])));
  raw[i+3]=255;
}
function crc32(data) {
  let crc=0xffffffff;
  for(const byte of data) {
    crc^=byte;
    for(let k=0;k<8;k++) crc=(crc>>>1)^((crc&1)?0xedb88320:0);
  }
  return (crc^0xffffffff)>>>0;
}
function chunk(type,data) {
  const name=Buffer.from(type),len=Buffer.alloc(4),crc=Buffer.alloc(4);
  len.writeUInt32BE(data.length); crc.writeUInt32BE(crc32(Buffer.concat([name,data])));
  return Buffer.concat([len,name,data,crc]);
}
const header=Buffer.alloc(13);
header.writeUInt32BE(w,0);header.writeUInt32BE(h,4);header[8]=8;header[9]=6;
const png=Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),
  chunk("IHDR",header),chunk("IDAT",zlib.deflateSync(raw)),chunk("IEND",Buffer.alloc(0))]);
const out=path.resolve(__dirname,"../../assets/blender/vfx_study/shader_masks.png");
fs.writeFileSync(out,png);
console.log(out,png.length);
