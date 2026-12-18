function frameTimeStudy(time,fps) { return Math.floor(time*fps+1e-9)/fps; }
function angleStudy(time,rpm) { return time*rpm*Math.PI/30; }
function shutterTimes(time,fps,degrees,samples) {
  const exposure=degrees/360/fps;
  return Array.from({length:samples},(_,i)=>time+((i+.5)/samples-.5)*exposure);
}
if(typeof module!=="undefined" && module.exports) module.exports={frameTimeStudy,angleStudy,shutterTimes};
if(typeof document!=="undefined") {
  const canvas=document.getElementById("shutter"),ctx=canvas.getContext("2d");
  const el=id=>document.getElementById(id);
  const layer=document.createElement("canvas");layer.width=300;layer.height=300;
  const lc=layer.getContext("2d");
  let playing=!window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  let time=0,last=null;
  function rotor(c,a) {
    c.save();c.translate(150,150);c.rotate(a);
    c.fillStyle="#81e0d6";
    for(let j=0;j<3;j++) {
      c.rotate(Math.PI*2/3);
      c.beginPath();c.moveTo(9,-5);c.lineTo(111,-16);
      c.quadraticCurveTo(128,0,111,16);c.lineTo(9,5);c.closePath();c.fill();
    }
    c.fillStyle="#e8c48d";c.beginPath();c.arc(0,0,12,0,Math.PI*2);c.fill();c.restore();
  }
  function panel(x,times,rpm) {
    lc.clearRect(0,0,300,300);
    lc.globalCompositeOperation="lighter";lc.globalAlpha=1/times.length;
    for(const t of times) rotor(lc,angleStudy(t,rpm));
    lc.globalAlpha=1;lc.globalCompositeOperation="source-over";
    ctx.fillStyle="#102a39";ctx.fillRect(x,0,300,300);
    ctx.drawImage(layer,x,0);
  }
  function draw() {
    const fps=+el("fps").value,rpm=+el("rpm").value,shutter=+el("angle").value;
    const samples=+el("samples").value,t=frameTimeStudy(time,fps);
    ctx.fillStyle="#10212c";ctx.fillRect(0,0,620,300);
    panel(0,[t],rpm);panel(320,shutterTimes(t,fps,shutter,samples),rpm);
    for(const id of ["fps","rpm","angle","samples"]) el(id+"Out").textContent=el(id).value;
    el("play").textContent=playing?"Pause":"Play";
  }
  function tick(now) {
    if(last!==null && playing) time+=Math.min(.1,(now-last)/1000)*.25;
    last=now;draw();requestAnimationFrame(tick);
  }
  el("play").onclick=()=>{playing=!playing;};
  el("step").onclick=()=>{playing=false;const fps=+el("fps").value;time=frameTimeStudy(time,fps)+1/fps;draw();};
  requestAnimationFrame(tick);
}
