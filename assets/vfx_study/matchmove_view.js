const trackCanvas=document.getElementById("tracks"),trackCtx=trackCanvas.getContext("2d");
const trackEl=id=>document.getElementById(id);
function drawTrack() {
  const noise=+trackEl("noise").value,focal=+trackEl("focal").value;
  const {points,observed}=makeTrack(noise,trackEl("flat").checked);
  const pose=fitTrack(points,observed,focal);
  trackCtx.fillStyle="#183344";trackCtx.fillRect(0,0,800,450);
  trackCtx.strokeStyle="#29495a";
  for(let x=0;x<800;x+=40) {trackCtx.beginPath();trackCtx.moveTo(x,0);trackCtx.lineTo(x,450);trackCtx.stroke();}
  for(let y=0;y<450;y+=40) {trackCtx.beginPath();trackCtx.moveTo(0,y);trackCtx.lineTo(800,y);trackCtx.stroke();}
  points.forEach((p,i)=>{
    const q=projectTrack(p,pose,focal),o=observed[i];
    trackCtx.strokeStyle="#ffb65c";
    trackCtx.beginPath();trackCtx.moveTo(o[0],o[1]);trackCtx.lineTo(q[0],q[1]);trackCtx.stroke();
    trackCtx.strokeStyle="#65e2c3";trackCtx.beginPath();
    trackCtx.arc(o[0],o[1],5,0,Math.PI*2);trackCtx.stroke();
    trackCtx.strokeStyle="#ffb65c";trackCtx.beginPath();
    trackCtx.moveTo(q[0]-4,q[1]);trackCtx.lineTo(q[0]+4,q[1]);
    trackCtx.moveTo(q[0],q[1]-4);trackCtx.lineTo(q[0],q[1]+4);trackCtx.stroke();
  });
  trackEl("error").textContent="RMS reprojection error: "+errorTrack(points,observed,pose,focal).toFixed(3)+" px";
  trackEl("noiseOut").textContent=noise+" px";
  trackEl("focalOut").textContent=focal+" px";
}
document.querySelectorAll("input").forEach(el=>el.addEventListener("input",drawTrack));
drawTrack();
