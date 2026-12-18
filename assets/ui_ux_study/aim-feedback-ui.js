(() => {
  const el = id => document.getElementById(id);
  const canvas = el("aim-scene"), ctx = canvas.getContext("2d");
  const ring = new AimFeedback.AimFeedback();
  const fish = [22, 8], scale = 20;
  let pointer = null, previous = null;
  function evaluate(point) {
    if (point[1] >= 16) return { target: point, state: "invalid" };
    if (el("snap").checked && Math.hypot(point[0] - fish[0], point[1] - fish[1]) <= 3) {
      return { target: fish, state: "snapped" };
    }
    return { target: point, state: "water" };
  }
  function position(event) {
    const r = canvas.getBoundingClientRect();
    return [(event.clientX - r.left) / r.width * 40, (event.clientY - r.top) / r.height * 24];
  }
  function circle(point, radius, color, fill = false) {
    ctx.beginPath();
    ctx.arc(point[0] * scale, point[1] * scale, radius * scale, 0, Math.PI * 2);
    if (fill) { ctx.fillStyle = color; ctx.fill(); }
    else { ctx.strokeStyle = color; ctx.lineWidth = 3; ctx.stroke(); }
  }
  function draw(now) {
    const dt = previous === null ? 0 : (now - previous) / 1000;
    previous = now;
    ctx.fillStyle = "#278dac"; ctx.fillRect(0, 0, 800, 320);
    ctx.fillStyle = "#759b65"; ctx.fillRect(0, 320, 800, 160);
    circle(fish, .7, "#143f54", true);
    ctx.fillStyle = "#edf5f8"; ctx.font = "16px system-ui";
    ctx.fillText("Fish", fish[0] * scale + 18, fish[1] * scale + 5);
    if (pointer) {
      const { target, state } = evaluate(pointer);
      const error = ring.update(target, 2, state, dt);
      const color = { water: "#5feb9b", snapped: "#87ffc3", invalid: "#eb5555" }[state];
      circle(ring.position, ring.radius, color);
      if (el("show-target").checked) circle(target, .22, "#fff", true);
      const status = state + " · ring offset " + error.toFixed(2) + " units";
      if (el("aim-status").textContent !== status) el("aim-status").textContent = status;
    }
    requestAnimationFrame(draw);
  }
  canvas.addEventListener("pointermove", event => { pointer = position(event); });
  function record() {
    if (!ring.target) return;
    const fmt = p => p.map(n => n.toFixed(1)).join(", ");
    el("aim-click").textContent = "Last evaluated " + ring.state + " target (" + fmt(ring.target) +
      ") · visible ring (" + fmt(ring.position) + ").";
  }
  canvas.addEventListener("pointerleave", () => {
    pointer = null; ring.hide();
    el("aim-status").textContent = "Move over the scene to begin.";
  });
  canvas.addEventListener("pointerdown", event => {
    pointer = position(event);
    record();
  });
  canvas.addEventListener("keydown", event => {
    const delta = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[event.key];
    if (event.key === "Enter") { event.preventDefault(); record(); return; }
    if (!delta) return;
    event.preventDefault();
    const p = pointer ?? [20, 12];
    pointer = [Math.max(0, Math.min(40, p[0] + delta[0])), Math.max(0, Math.min(24, p[1] + delta[1]))];
  });
  el("reset").addEventListener("click", () => {
    pointer = null; ring.hide();
    el("aim-status").textContent = "Move over the scene to begin.";
    el("aim-click").textContent = "No target recorded.";
  });
  requestAnimationFrame(draw);
})();
