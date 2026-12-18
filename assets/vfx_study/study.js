/* Pure motion functions are also exported for offline checks. */
function clampStudy(x, lo, hi) { return Math.max(lo, Math.min(hi, x)); }
function progressStudy(t, start, duration) { return clampStudy((t - start) / duration, 0, 1); }
function easeStudy(u, curve) { return curve === "ease" ? 1 - Math.pow(1 - u, 3) : u; }
function randomStudy(i, salt) {
  const n = Math.sin(i * 127.1 + salt * 311.7 + 19.3) * 43758.5453;
  return n - Math.floor(n);
}
function dropletStudy(i, t) {
  const delay = randomStudy(i, 1) * .10;
  const age = t - delay;
  const life = .42 + randomStudy(i, 2) * .40;
  const angle = randomStudy(i, 3) * Math.PI * 2;
  const lateral = 35 + randomStudy(i, 4) * 105;
  const vertical = 125 + randomStudy(i, 5) * 150;
  const height = vertical * age - 245 * age * age;
  return {
    alive: age >= 0 && age < life && height >= 0,
    x: Math.cos(angle) * lateral * age,
    depth: Math.sin(angle) * lateral * age * .32,
    height,
    opacity: 1 - clampStudy(age / life, 0, 1),
    size: 1.5 + randomStudy(i, 6) * 2.8
  };
}
if (typeof module !== "undefined" && module.exports) {
  module.exports = { clampStudy, progressStudy, easeStudy, dropletStudy };
}
if (typeof document !== "undefined") {
  const el = id => document.getElementById(id);
  const ctx = el("stage").getContext("2d");
  let time = 0, playing = !window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  let last = null;
  const duration = 1.6;
  function ellipse(x, y, rx, ry, color, width) {
    if (rx <= 0 || ry <= 0) return;
    ctx.beginPath();
    ctx.ellipse(x, y, rx, ry, 0, 0, Math.PI * 2);
    ctx.strokeStyle = color; ctx.lineWidth = width; ctx.stroke();
  }
  function render() {
    const bg = el("background").value;
    const gray = bg === "gray", night = bg === "night";
    const ink = gray ? "235,235,235" : night ? "135,215,240" : "179,242,240";
    const color = a => "rgba(" + ink + "," + clampStudy(a, 0, 1) + ")";
    const sky = ctx.createLinearGradient(0, 0, 0, 240);
    sky.addColorStop(0, gray ? "#505050" : night ? "#111b36" : "#387895");
    sky.addColorStop(1, gray ? "#929292" : night ? "#284966" : "#85bcc1");
    ctx.fillStyle = sky; ctx.fillRect(0, 0, 900, 220);
    const water = ctx.createLinearGradient(0, 220, 0, 430);
    water.addColorStop(0, gray ? "#666" : night ? "#203855" : "#367d8d");
    water.addColorStop(1, gray ? "#333" : night ? "#101b31" : "#174456");
    ctx.fillStyle = water; ctx.fillRect(0, 220, 900, 210);
    ctx.strokeStyle = "rgba(220,240,245,.35)"; ctx.lineWidth = 1;
    ctx.beginPath(); ctx.moveTo(0, 220); ctx.lineTo(900, 220); ctx.stroke();
    for (let i = 0; i < 28; i++) {
      const x = (i * 137 + 23) % 900, y = 235 + (i * 37) % 185;
      ctx.strokeStyle = "rgba(210,240,245,.10)";
      ctx.beginPath(); ctx.moveTo(x, y); ctx.lineTo(x + 16 + (y - 220) * .12, y); ctx.stroke();
    }
    const curve = el("curve").value;
    if (el("rings").checked) {
      [0, .16, .32].forEach((delay, index) => {
        const u = progressStudy(time, delay, 1.25 - index * .12);
        if (u <= 0 || u >= 1) return;
        const r = 12 + 220 * easeStudy(u, curve);
        ellipse(450, 240 + index * 2, r, r * .25, color((1 - u) * .9), 3 - u * 1.5);
      });
    }
    const crownU = progressStudy(time, 0, .38);
    if (el("crown").checked && crownU > 0 && crownU < 1) {
      const h = Math.sin(crownU * Math.PI) * 55;
      const radius = 18 + crownU * 48;
      ctx.beginPath(); ctx.moveTo(450 - radius, 240);
      for (let j = 0; j <= 12; j++) {
        const x = 450 - radius + 2 * radius * j / 12;
        const y = 240 - h * (j % 2 ? .45 : 1) * Math.sin(j / 12 * Math.PI);
        ctx.lineTo(x, y);
      }
      ctx.lineTo(450 + radius, 240); ctx.closePath();
      ctx.fillStyle = color((1 - crownU) * .7); ctx.fill();
    }
    let alive = 0;
    for (let i = 0; i < Number(el("count").value); i++) {
      const d = dropletStudy(i, time);
      if (!d.alive || !el("drops").checked) continue;
      alive++;
      ctx.beginPath();
      ctx.ellipse(450 + d.x, 240 + d.depth - d.height, d.size * .65, d.size * 1.25, 0, 0, Math.PI * 2);
      ctx.fillStyle = color(d.opacity); ctx.fill();
    }
    el("countValue").textContent = el("count").value;
    el("timeValue").textContent = time.toFixed(2) + " s";
    el("time").value = time;
    el("stats").textContent = "Visible droplets: " + alive + " · Study time: " + time.toFixed(2) + " s";
    el("play").textContent = playing ? "Pause" : "Play";
  }
  function tick(now) {
    if (last !== null && playing) {
      time = Math.min(duration, time + Math.min(.05, (now - last) / 1000) * Number(el("speed").value));
      if (time >= duration) playing = false;
    }
    last = now; render(); requestAnimationFrame(tick);
  }
  el("replay").onclick = () => { time = 0; playing = true; };
  el("play").onclick = () => { if (time >= duration) time = 0; playing = !playing; };
  el("time").oninput = () => { time = Number(el("time").value); playing = false; render(); };
  el("compare").onclick = () => {
    el("curve").value = "ease"; el("count").value = 24; el("speed").value = "1";
    el("background").value = "day";
    ["rings", "crown", "drops"].forEach(id => { el(id).checked = true; });
    time = 0; playing = false; render();
  };
  document.querySelectorAll("input, select").forEach(control => control.addEventListener("input", render));
  requestAnimationFrame(tick);
}
