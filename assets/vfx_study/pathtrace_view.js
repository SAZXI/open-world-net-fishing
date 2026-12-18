const ptCanvas=document.getElementById("trace"),ptCtx=ptCanvas.getContext("2d");
const ptEl=id=>document.getElementById(id);
const ptW=ptCanvas.width,ptH=ptCanvas.height;
let ptSum=new Float64Array(ptW*ptH*3),ptSamples=0,ptRunning=true;
function resetPT() {
  ptSum.fill(0);ptSamples=0;ptRunning=true;
}
function passPT() {
  const bounces=+ptEl("bounces").value,direct=ptEl("direct").checked;
  for(let y=0;y<ptH;y++) for(let x=0;x<ptW;x++) {
    const i=(y*ptW+x)*3;
    const rng=randomPT(Math.imul(ptSamples+1,747796405)^Math.imul(y*ptW+x+1,2891336453));
    const color=pixelPT(x,y,ptW,ptH,rng,bounces,direct);
    for(let c=0;c<3;c++) ptSum[i+c]+=color[c];
  }
  ptSamples++;
  const image=ptCtx.createImageData(ptW,ptH);
  for(let i=0;i<ptW*ptH;i++) {
    for(let c=0;c<3;c++) image.data[4*i+c]=Math.round(255*displayPT(ptSum[3*i+c]/ptSamples));
    image.data[4*i+3]=255;
  }
  ptCtx.putImageData(image,0,0);
}
function tickPT() {
  if(ptRunning && ptSamples<+ptEl("limit").value) passPT();
  ptEl("stats").textContent="Samples per pixel: "+ptSamples+" · Bounces: "+ptEl("bounces").value;
  ptEl("play").textContent=ptRunning?"Pause":"Resume";
  requestAnimationFrame(tickPT);
}
for(const id of ["bounces","direct","limit"]) ptEl(id).addEventListener("input",resetPT);
ptEl("play").onclick=()=>{ptRunning=!ptRunning;};
ptEl("reset").onclick=resetPT;
requestAnimationFrame(tickPT);
