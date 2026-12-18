const shaderCanvas=document.getElementById("shader");
const shaderCtx=shaderCanvas.getContext("2d");
const shaderEl=id=>document.getElementById(id);
let shaderPlaying=!window.matchMedia("(prefers-reduced-motion: reduce)").matches;
let shaderTime=0,shaderLast=null,shaderDrawn=0,shaderDirty=true;
function renderShader() {
  const image=shaderCtx.createImageData(shaderCanvas.width,shaderCanvas.height);
  const mode=shaderEl("mode").value,threshold=+shaderEl("threshold").value;
  const width=+shaderEl("width").value,warp=+shaderEl("warp").value;
  const tiles=+shaderEl("tiles").value;
  for(let y=0;y<shaderCanvas.height;y++) for(let x=0;x<shaderCanvas.width;x++) {
    const u=x/shaderCanvas.width*tiles,v=y/shaderCanvas.height*tiles;
    const [value,edge]=shadeStudy(mode,u,v,shaderTime,threshold,width,warp);
    const i=(y*shaderCanvas.width+x)*4;
    if(mode==="dissolve") {
      image.data[i]=Math.round(20+value*55+edge*180);
      image.data[i+1]=Math.round(35+value*100+edge*85);
      image.data[i+2]=Math.round(48+value*140);
    } else if(mode==="caustics" || mode==="ring") {
      image.data[i]=Math.round(16+value*100);
      image.data[i+1]=Math.round(55+value*170);
      image.data[i+2]=Math.round(76+value*170);
    } else {
      const c=Math.round(value*255);
      image.data[i]=image.data[i+1]=image.data[i+2]=c;
    }
    image.data[i+3]=255;
  }
  shaderCtx.putImageData(image,0,0);
  for(const id of ["threshold","width","warp","tiles"]) shaderEl(id+"Out").textContent=shaderEl(id).value;
  shaderEl("play").textContent=shaderPlaying?"Pause":"Play";
}
function shaderFrame(now) {
  if(shaderLast!==null && shaderPlaying) shaderTime+=Math.min(.1,(now-shaderLast)/1000);
  shaderLast=now;
  if(shaderDirty || (shaderPlaying && now-shaderDrawn>100)) {
    renderShader(); shaderDrawn=now; shaderDirty=false;
  }
  requestAnimationFrame(shaderFrame);
}
document.querySelectorAll("input,select").forEach(el=>el.addEventListener("input",()=>{shaderDirty=true;}));
shaderEl("play").onclick=()=>{shaderPlaying=!shaderPlaying;shaderDirty=true;};
requestAnimationFrame(shaderFrame);
