const volumeCanvas=document.getElementById("volume"),volumeCtx=volumeCanvas.getContext("2d");
const volumeEl=id=>document.getElementById(id);
function drawVolume() {
  const sigma=+volumeEl("density").value,g=+volumeEl("g").value;
  const steps=+volumeEl("steps").value,homogeneous=volumeEl("uniform").checked;
  const light=+volumeEl("light").value,mode=volumeEl("view").value;
  const image=volumeCtx.createImageData(volumeCanvas.width,volumeCanvas.height);
  for(let y=0;y<volumeCanvas.height;y++) for(let x=0;x<volumeCanvas.width;x++) {
    const wx=(x+.5)/volumeCanvas.width*4-2,wy=1.2-(y+.5)/volumeCanvas.height*2.4;
    const result=integrateVolume(wx,wy,{sigma,g,steps,homogeneous,light});
    const i=(y*volumeCanvas.width+x)*4;
    for(let c=0;c<3;c++) {
      const linear=mode==="trans"?result.trans:result.rgb[c];
      const mapped=mode==="trans"?linear:linear/(1+linear);
      image.data[i+c]=Math.round(255*Math.pow(Math.max(0,mapped),1/2.2));
    }
    image.data[i+3]=255;
  }
  volumeCtx.putImageData(image,0,0);
  for(const id of ["density","g","steps","light"]) volumeEl(id+"Out").textContent=volumeEl(id).value;
}
let pendingVolume=false;
document.querySelectorAll("input,select").forEach(el=>el.addEventListener("input",()=>{
  if(!pendingVolume) {
    pendingVolume=true;
    requestAnimationFrame(()=>{pendingVolume=false;drawVolume();});
  }
}));
drawVolume();
