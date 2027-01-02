/* Deterministic 2D design sketches. These are not Roblox renderers. */
const FishnettStudy = (() => {
  const clamp = x => Math.max(0, Math.min(1, x));
  const phase = (t, start, length) => clamp((t - start) / length);
  const out = x => 1 - (1 - clamp(x)) ** 3;
  const noise = i => {
    const n = Math.sin(i * 127.1 + 19.3) * 43758.5453;
    return n - Math.floor(n);
  };
  function ellipse(c, x, y, rx, ry, color, alpha = 1) {
    if (rx <= 0 || ry <= 0 || alpha <= 0) return;
    c.globalAlpha = clamp(alpha);
    c.fillStyle = color;
    c.beginPath(); c.ellipse(x, y, rx, ry, 0, 0, Math.PI * 2); c.fill();
    c.globalAlpha = 1;
  }
  function line(c, points, color, width, alpha = 1) {
    if (alpha <= 0 || width <= 0) return;
    c.globalAlpha = clamp(alpha); c.strokeStyle = color; c.lineWidth = width;
    c.lineCap = "round"; c.lineJoin = "round"; c.beginPath();
    points.forEach(([x,y], i) => i ? c.lineTo(x,y) : c.moveTo(x,y));
    c.stroke(); c.globalAlpha = 1;
  }
  function polygon(c, points, color, alpha = 1) {
    c.globalAlpha = clamp(alpha); c.fillStyle = color; c.beginPath();
    points.forEach(([x,y], i) => i ? c.lineTo(x,y) : c.moveTo(x,y));
    c.closePath(); c.fill(); c.globalAlpha = 1;
  }
  function arc(c, x, y, rx, ry, a, b, color, width, alpha) {
    if (rx <= 0 || ry <= 0 || alpha <= 0) return;
    c.globalAlpha = clamp(alpha); c.strokeStyle = color; c.lineWidth = width;
    c.beginPath(); c.ellipse(x,y,rx,ry,0,a,b); c.stroke(); c.globalAlpha = 1;
  }
  function splash(c,t,study) {
    const x=260,y=208, foam="#e2faff", blue="#8bd7df";
    for(let j=0;j<2;j++) {
      const u=phase(t,study ? j*.16 : 0, .78);
      if(u<=0 || u>=1) continue;
      const v=study ? out(u) : u, r=26+v*(j?140:112);
      if(study && j) {
        for(let k=0;k<5;k++) {
          const a=k*Math.PI*2/5+.2;
          arc(c,x,y,r,r*.32,a,a+.75-v*.23,blue,3*(1-v)+.5,1-u);
        }
      } else arc(c,x,y,r,r*.32,0,Math.PI*2,foam,study ? 3*(1-v)+.5 : 3,1-u);
    }
    for(let i=0;i<18;i++) {
      const delay=study ? noise(i+1)*.10 : 0;
      const u=phase(t,delay,.58);
      if(u<=0 || u>=1) continue;
      const a=i*2.39996, speed=study ? .7+noise(i+22)*.6 : 1;
      const dx=Math.cos(a)*u*85*speed, dy=Math.sin(a)*u*28*speed;
      const h=Math.sin(Math.PI*u)*(study ? 24+noise(i+55)*53 : 50);
      ellipse(c,x+dx,y+dy-h,study ? 2.4*(1-u)+.5 : 2.5,study ? 5*(1-u)+.7 : 2.5,foam,1-u*.75);
    }
    if(study && t<.24) {
      const u=t/.24;
      for(let i=0;i<7;i++) {
        const a=i*Math.PI*2/7;
        const dx=Math.cos(a)*27*(1+u), dy=Math.sin(a)*9*(1+u);
        polygon(c,[[x+dx-4,y+dy],[x+dx,y+dy-18*(1-u)],[x+dx+5,y+dy]],foam,1-u);
      }
    }
  }
  function mutation(c,t,study) {
    const x=260,y=171;
    polygon(c,[[x-54,y],[x-92,y-27],[x-83,y],[x-92,y+27]],"#618996");
    polygon(c,[[x-25,y-20],[x-5,y-41],[x+20,y-22]],"#517783");
    ellipse(c,x,y,61,26,"#719daa");
    ellipse(c,x+40,y-5,4,4,"#152b36");
    if(study) {
      for(let i=0;i<5;i++) {
        const px=x-34+i*14, h=9+Math.sin(Math.PI*i/4)*13;
        polygon(c,[[px-6,y-18],[px-2,y-20-h],[px+6,y-18],[px,y-14]],"#a8eaff",.85);
      }
      for(let i=0;i<8;i++) {
        const u=(t+noise(i+8))%1;
        const px=x-36+noise(i+23)*65;
        polygon(c,[[px,y+22+u*36],[px+2,y+18+u*36],[px+4,y+22+u*36],[px+2,y+26+u*36]],"#a8eaff",Math.sin(Math.PI*u)*.8);
      }
    } else {
      for(let i=0;i<26;i++) {
        const a=i*Math.PI*2/26+t*1.5;
        ellipse(c,x+Math.cos(a)*73,y+Math.sin(a)*39,4,4,"#a8eaff",.85);
      }
    }
  }
  function wake(c,t,study) {
    const x=325,y=168;
    polygon(c,[[x-35,y-15],[x+19,y-15],[x+42,y],[x+19,y+15],[x-35,y+15]],"#bda478");
    polygon(c,[[x-22,y-10],[x+14,y-10],[x+25,y],[x+14,y+10],[x-22,y+10]],"#536d77");
    for(const side of [-1,1]) {
      if(study) {
        for(let i=0;i<6;i++) {
          const u=(i/6+t*.25)%1, px=x-38-u*150, py=y+side*(10+u*37);
          line(c,[[px,py],[px-13*(1-u)-3,py+side*3]],"#dcf5f7",3*(1-u)+.6,1-u);
        }
      } else line(c,[[x-38,y+side*10],[x-188,y+side*47]],"#dcf5f7",3,.85);
    }
  }
  function event(c,t,study) {
    for(let i=0;i<35;i++) {
      const x=20+noise(i+90)*480, y=15+((noise(i+160)*280+t*150)%280);
      line(c,[[x,y],[x-5,y+14]],"#b4dbe9",1,study ? .28 : .65);
    }
    const x=260,y=210;
    if(study) {
      for(let i=0;i<3;i++) {
        const px=x-50+i*36;
        line(c,[[px,y-10],[px+13,y],[px,y+10]],"#ffd69a",3,.85);
      }
    } else arc(c,x,y,65,22,0,Math.PI*2,"#ffd69a",5,.9);
  }
  function draw(c,kind,t,study,background,gray) {
    c.save();
    if(gray) c.filter="grayscale(1)";
    c.fillStyle=background==="day" ? "#478c99" : "#193b52";
    c.fillRect(0,0,520,350);
    for(let i=0;i<18;i++) {
      const x=noise(i+300)*500, y=noise(i+400)*340;
      line(c,[[x,y],[x+15+noise(i+500)*30,y-2]],"#a3d2d8",1,.15);
    }
    ({splash,mutation,wake,event}[kind] || splash)(c,t,study);
    c.restore();
  }
  return {clamp,phase,out,noise,draw};
})();
if(typeof module!=="undefined" && module.exports) module.exports=FishnettStudy;
if(typeof document!=="undefined") {
  const el=id=>document.getElementById(id);
  const ctx=el("stage").getContext("2d");
  const notes={
    splash:"Look for a crisp contact, staggered droplets and a delayed ripple that separates into arcs.",
    mutation:"Compare an outline of sparks with frost anchored to the dorsal silhouette. Check whether the fish stays readable.",
    wake:"Compare a continuous line with short foam strokes that spread and fade behind the hull.",
    event:"Compare uniform rain and a ring with quieter rain and directional storm accents."
  };
  let t=0,playing=!(typeof window!=="undefined" && window.matchMedia("(prefers-reduced-motion: reduce)").matches),last=null;
  function render() {
    const kind=el("effect").value;
    for(let i=0;i<2;i++) {
      ctx.save(); ctx.translate(i*520,0);
      ctx.beginPath(); ctx.rect(0,0,520,350); ctx.clip();
      FishnettStudy.draw(ctx,kind,t,i===1,el("background").value,el("view").value==="gray");
      ctx.restore();
    }
    el("time").value=String(t);
    el("timeValue").textContent=t.toFixed(3);
    el("note").textContent=notes[kind];
    el("play").textContent=playing ? "Pause" : "Play";
  }
  function tick(now) {
    if(last!==null && playing) t=(t+Math.min(.05,(now-last)/1000)/2.2)%1;
    last=now; render(); requestAnimationFrame(tick);
  }
  el("play").addEventListener("click",()=>{playing=!playing; render();});
  el("replay").addEventListener("click",()=>{t=0; playing=true; render();});
  el("time").addEventListener("input",()=>{t=Number(el("time").value); playing=false; render();});
  for(const id of ["effect","background","view"]) el(id).addEventListener("change",()=>{t=0; render();});
  requestAnimationFrame(tick);
}
