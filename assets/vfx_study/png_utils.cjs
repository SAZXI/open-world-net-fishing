const fs=require("node:fs");
const zlib=require("node:zlib");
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
  len.writeUInt32BE(data.length);crc.writeUInt32BE(crc32(Buffer.concat([name,data])));
  return Buffer.concat([len,name,data,crc]);
}
function writePng(file,w,h,rgba) {
  if(rgba.length!==w*h*4) throw new Error("Invalid RGBA length");
  const raw=Buffer.alloc((w*4+1)*h);
  for(let y=0;y<h;y++) rgba.copy(raw,y*(w*4+1)+1,y*w*4,(y+1)*w*4);
  const header=Buffer.alloc(13);
  header.writeUInt32BE(w,0);header.writeUInt32BE(h,4);header[8]=8;header[9]=6;
  fs.writeFileSync(file,Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),
    chunk("IHDR",header),chunk("IDAT",zlib.deflateSync(raw)),chunk("IEND",Buffer.alloc(0))]));
}
module.exports={writePng};
