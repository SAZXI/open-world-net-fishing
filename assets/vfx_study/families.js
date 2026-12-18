function sampleFamily(kind, id, age, life, wind, rand) {
  const u = Math.max(0, Math.min(1, age / life));
  const fade = Math.min(1, u * 8) * (1 - u);
  const side = rand(id, 1) * 2 - 1;
  const phase = rand(id, 2) * Math.PI * 2;
  if (kind === "rain") {
    return { x: side * 370 + wind * age * 100, y: -260 + u * 510,
      size: 1, alpha: fade * .8, color: "180,220,245" };
  }
  if (kind === "magic") {
    const a = phase + u * 5;
    const r = 35 + rand(id, 3) * 85;
    return { x: Math.cos(a) * r + wind * age * 45, y: -u * 220 + Math.sin(a) * 22,
      size: 4 + 7 * rand(id, 4), alpha: fade, color: "80,205,255" };
  }
  const fire = kind === "fire";
  return {
    x: side * (fire ? 32 * (1 - u) : 22 + 45 * u) + wind * age * 52
      + Math.sin(phase + u * 7) * (fire ? 14 : 22) * u,
    y: -u * (fire ? 205 : 240),
    size: fire ? 15 + 20 * (1 - u) : 15 + 58 * u,
    alpha: fade * (fire ? .9 : .5),
    color: fire ? (u < .35 ? "255,205,70" : "255,91,22") : "155,180,195"
  };
}
function hashFamily(id, salt) {
  const n = Math.sin(id * 127.1 + salt * 311.7 + 19.3) * 43758.5453;
  return n - Math.floor(n);
}
if (typeof module !== "undefined" && module.exports) module.exports = { sampleFamily, hashFamily };
if (typeof document !== "undefined") {
  const el = id => document.getElementById(id);
  const ctx = el("scene").getContext("2d");
  let playing = !window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  let time = 3, last = null;
  function render() {
    const kind = el("family").value, rate = +el("rate").value, life = +el("life").value;
    const size = +el("size").value, wind = +el("wind").value;
    const light = el("bg").value === "light";
    ctx.globalCompositeOperation = "source-over";
    ctx.globalAlpha = 1;
    ctx.fillStyle = light ? "#c0d5d9" : "#172b3b"; ctx.fillRect(0, 0, 900, 430);
    ctx.fillStyle = light ? "#77969b" : "#304b58"; ctx.fillRect(0, 335, 900, 95);
    ctx.fillStyle = light ? "#57777c" : "#49646f";
    ctx.beginPath(); ctx.ellipse(450, 338, 92, 15, 0, 0, Math.PI * 2); ctx.fill();
    ctx.globalCompositeOperation = el("blend").value === "add" ? "lighter" : "source-over";
    let live = 0;
    const newest = Math.floor(time * rate);
    for (let i = Math.max(0, newest - Math.ceil(rate * life)); i <= newest; i++) {
      const age = time - i / rate;
      if (age < 0 || age >= life) continue;
      const p = sampleFamily(kind, i, age, life, wind, hashFamily);
      const x = 450 + p.x, y = (kind === "rain" ? 95 : 330) + p.y;
      ctx.globalAlpha = p.alpha;
      if (kind === "rain") {
        ctx.strokeStyle = "rgb(" + p.color + ")";
        ctx.lineWidth = Math.max(1, size * 1.5);
        ctx.beginPath(); ctx.moveTo(x, y); ctx.lineTo(x + wind * 8 * size, y + 18 * size); ctx.stroke();
      } else {
        const r = p.size * size;
        const gradient = ctx.createRadialGradient(x, y, 0, x, y, r);
        gradient.addColorStop(0, "rgba(" + p.color + ",1)");
        gradient.addColorStop(1, "rgba(" + p.color + ",0)");
        ctx.fillStyle = gradient; ctx.fillRect(x-r, y-r, r*2, r*2);
      }
      live++;
    }
    ctx.globalAlpha = 1; ctx.globalCompositeOperation = "source-over";
    el("stats").textContent = "Live samples " + live + " · Rate × lifetime " + (rate*life).toFixed(0);
    ["rate","life","size","wind"].forEach(id => { el(id+"Out").textContent = el(id).value; });
    el("play").textContent = playing ? "Pause" : "Play";
  }
  function tick(now) {
    if (last !== null && playing) time += Math.min(.05, (now-last)/1000);
    last = now; render(); requestAnimationFrame(tick);
  }
  el("play").onclick = () => { playing = !playing; };
  el("reset").onclick = () => {
    const defaults = { family:"smoke",rate:"60",life:"1.6",size:"1",wind:".2",blend:"normal",bg:"dark" };
    Object.entries(defaults).forEach(([id,value]) => { el(id).value = value; });
    time = 3; render();
  };
  requestAnimationFrame(tick);
}
