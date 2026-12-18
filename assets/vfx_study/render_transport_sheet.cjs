const path=require("node:path");
const {writePng}=require("./png_utils.cjs");
const {randomPT,pixelPT,displayPT}=require("./pathtrace.js");
const w=240,h=140,rgba=Buffer.alloc(w*2*h*2*4);
const cases=[
  {samples:1,bounces:5,direct:true},
  {samples:32,bounces:5,direct:true},
  {samples:32,bounces:5,direct:false},
  {samples:32,bounces:1,direct:true}
];
cases.forEach(({samples,bounces,direct},panel)=>{
  for(let y=0;y<h;y++) for(let x=0;x<w;x++) {
    const sum=[0,0,0];
    for(let s=0;s<samples;s++) {
      const rng=randomPT(Math.imul(s+1,747796405)^Math.imul(y*w+x+1,2891336453));
      const rgb=pixelPT(x,y,w,h,rng,bounces,direct);
      for(let c=0;c<3;c++) sum[c]+=rgb[c];
    }
    const i=(((Math.floor(panel/2)*h+y)*(w*2))+(panel%2)*w+x)*4;
    for(let c=0;c<3;c++) rgba[i+c]=Math.round(255*displayPT(sum[c]/samples));
    rgba[i+3]=255;
  }
  console.log("Rendered panel",panel+1);
});
writePng(path.resolve(__dirname,"../../assets/blender/vfx_study/light_transport.png"),w*2,h*2,rgba);
