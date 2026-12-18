const path=require("node:path");
const {writePng}=require("./png_utils.cjs");
const {integrateVolume}=require("./volume.js");
const w=180,h=108,rgba=Buffer.alloc(w*2*h*2*4);
const cases=[
  {homogeneous:true,g:0},{homogeneous:false,g:0},
  {homogeneous:false,g:.7},{homogeneous:false,g:-.6}
];
for(let panel=0;panel<4;panel++) for(let y=0;y<h;y++) for(let x=0;x<w;x++) {
  const wx=(x+.5)/w*4-2,wy=1.2-(y+.5)/h*2.4;
  const {rgb}=integrateVolume(wx,wy,{sigma:1,steps:32,light:8,...cases[panel]});
  const i=(((Math.floor(panel/2)*h+y)*w*2)+(panel%2)*w+x)*4;
  for(let c=0;c<3;c++) rgba[i+c]=Math.round(255*Math.pow(rgb[c]/(1+rgb[c]),1/2.2));
  rgba[i+3]=255;
}
writePng(path.resolve(__dirname,"../../assets/blender/vfx_study/volume_scattering.png"),w*2,h*2,rgba);
console.log("Volume comparison rendered");
