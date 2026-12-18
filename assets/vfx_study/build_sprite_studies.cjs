const path=require("node:path");
const {writePng}=require("./png_utils.cjs");
const {fbmShader,smoothShader}=require("./shader.js");
const out=path.resolve(__dirname,"../../assets/blender/vfx_study");
const clamp=x=>Math.max(0,Math.min(1,x));
const rnd=i=>{const x=Math.sin(i*127.1+31.7)*43758.5453;return x-Math.floor(x);};
function sprite(kind,x,y,t) {
  const r=Math.hypot(x,y),a=Math.atan2(y,x);
  // Transparent gutters protect neighboring frames under filtering.
  const gutter=1-smoothShader(.82,.91,Math.max(Math.abs(x),Math.abs(y)));
  if(kind==="burst") {
    const radius=.10+.69*(1-Math.pow(1-t,3));
    const wave=radius*(1+.045*Math.sin(7*a+1)+.025*Math.sin(13*a));
    const ring=1-smoothShader(.012,.055*(1-.55*t),Math.abs(r-wave));
    let drops=0;
    for(let i=0;i<12;i++) {
      const angle=rnd(i+1)*Math.PI*2,dist=.08+t*(.35+.43*rnd(i+30));
      const dx=x-Math.cos(angle)*dist,dy=y-Math.sin(angle)*dist;
      drops=Math.max(drops,1-smoothShader(.008,.035*(1-.4*t),Math.hypot(dx,dy)));
    }
    return [255,255,255,clamp(Math.max(ring,drops)*Math.pow(1-t,.75)*gutter)];
  }
  if(kind==="smoke") {
    const n=fbmShader(x*.29+.5+t*.12,y*.29+.5-t*.08);
    const alpha=(1-smoothShader(.22,.84,r+(n-.5)*.30))*clamp(.45+n*.85);
    return [255,255,255,alpha*gutter];
  }
  const n=fbmShader(x*.38+.5,y*.32+.5-t*.35);
  const taper=.72*(1-.75*clamp((y+.7)/1.4));
  const center=.13*Math.sin(y*6+t*6);
  const shape=1-smoothShader(taper*.55,taper,Math.abs(x-center)+(n-.5)*.25);
  const vertical=smoothShader(-.9,-.52,y)*(1-smoothShader(.43,.86,y));
  const alpha=shape*vertical*gutter;
  const heat=clamp((.7-y)*.65+(1-n)*.3);
  return [255,Math.round(80+160*heat),Math.round(15+65*heat),alpha];
}
const kinds=["burst","smoke","fire"];
const preview=Buffer.alloc(1536*512*4);
for(const kind of kinds) {
  const w=512,h=512,rgba=Buffer.alloc(w*h*4);
  for(let y=0;y<h;y++) for(let x=0;x<w;x++) {
    const fx=Math.floor(x/128),fy=Math.floor(y/128),frame=fy*4+fx;
    const lx=((x%128)+.5)/64-1,ly=1-((y%128)+.5)/64;
    const [r,g,b,a]=sprite(kind,lx,ly,frame/15);
    const i=(y*w+x)*4;
    rgba[i]=r;rgba[i+1]=g;rgba[i+2]=b;rgba[i+3]=Math.round(clamp(a)*255);
  }
  const file=path.join(out,kind+"_flipbook.png");
  writePng(file,w,h,rgba);console.log(file);
  for(let y=0;y<h;y++) for(let x=0;x<w;x++) {
    const src=(y*w+x)*4,dst=(y*1536+x+kinds.indexOf(kind)*w)*4;
    const alpha=rgba[src+3]/255;
    for(let c=0;c<3;c++) preview[dst+c]=Math.round(rgba[src+c]*alpha+[20,36,48][c]*(1-alpha));
    preview[dst+3]=255;
  }
}
writePng(path.join(out,"sprite_preview.png"),1536,512,preview);
