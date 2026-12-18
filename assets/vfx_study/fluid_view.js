const canvasFluid=document.getElementById("fluid");
const ctxFluid=canvasFluid.getContext("2d");
const getFluid=id=>document.getElementById(id);
let simFluid=new FluidStudy(64);
let playingFluid=!window.matchMedia("(prefers-reduced-motion: reduce)").matches;
let lastFluid=null, accumulatorFluid=0, previousFluid=null;
const smallFluid=document.createElement("canvas");
smallFluid.width=smallFluid.height=64;
const smallCtxFluid=smallFluid.getContext("2d");
const imageFluid=smallCtxFluid.createImageData(64,64);
function drawFluid() {
  for(let y=0;y<64;y++) for(let x=0;x<64;x++) {
    const d=Math.min(1,simFluid.d[simFluid.ix(x+1,y+1)]*.6);
    const i=(y*64+x)*4;
    imageFluid.data[i]=20+Math.round(d*175);
    imageFluid.data[i+1]=38+Math.round(d*195);
    imageFluid.data[i+2]=55+Math.round(d*190);
    imageFluid.data[i+3]=255;
  }
  smallCtxFluid.putImageData(imageFluid,0,0);
  ctxFluid.imageSmoothingEnabled=true;
  ctxFluid.drawImage(smallFluid,0,0,512,512);
  getFluid("stats").textContent="Grid 64 × 64 · RMS divergence "+simFluid.divergence().toFixed(3);
  for(const id of ["visc","diff","buoy","wind"]) getFluid(id+"Out").textContent=getFluid(id).value;
  getFluid("play").textContent=playingFluid?"Pause":"Play";
}
function advanceFluid() {
  const wind=+getFluid("wind").value;
  simFluid.inject(32+Math.sin(performance.now()*.001)*1.2,59,wind/60,-2/60,.20);
  simFluid.step(1/60,+getFluid("visc").value,+getFluid("diff").value,+getFluid("buoy").value);
}
function frameFluid(now) {
  if(lastFluid!==null && playingFluid) {
    accumulatorFluid+=Math.min(.05,(now-lastFluid)/1000);
    let steps=0;
    while(accumulatorFluid>=1/60 && steps++<3) {
      advanceFluid(); accumulatorFluid-=1/60;
    }
  }
  lastFluid=now; drawFluid(); requestAnimationFrame(frameFluid);
}
function pointFluid(e) {
  const r=canvasFluid.getBoundingClientRect();
  const x=(e.clientX-r.left)/r.width*64+1, y=(e.clientY-r.top)/r.height*64+1;
  if(previousFluid) simFluid.inject(x,y,(x-previousFluid.x)*2,(y-previousFluid.y)*2,.7);
  previousFluid={x,y};
}
canvasFluid.addEventListener("pointerdown",e=>{ canvasFluid.setPointerCapture(e.pointerId); pointFluid(e); });
canvasFluid.addEventListener("pointermove",e=>{ if(previousFluid) pointFluid(e); });
for(const event of ["pointerup","pointercancel","lostpointercapture"])
  canvasFluid.addEventListener(event,()=>{ previousFluid=null; });
getFluid("play").onclick=()=>{ playingFluid=!playingFluid; };
getFluid("reset").onclick=()=>{ simFluid=new FluidStudy(64); accumulatorFluid=0; };
requestAnimationFrame(frameFluid);
