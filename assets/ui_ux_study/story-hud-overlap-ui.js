(() => {
  const el = id => document.getElementById(id);
  const devices = { desktop: [1524, 764, 58], compact: [666, 374, 58], small: [320, 240, 36] };
  function render() {
    const [w, h, top] = devices[el("device").value];
    const data = StoryHudOverlap.layout(w, h, top, el("story").value, el("phase").value, el("context").value);
    const rect = (r, color) => '<rect x="' + r.x + '" y="' + r.y + '" width="' + r.w +
      '" height="' + r.h + '" fill="' + color + '"/>';
    function draw(id, panel) {
      const svg = el(id);
      svg.setAttribute("viewBox", "0 0 " + w + " " + h);
      let s = rect({ x:0, y:0, w, h }, "#397f96") + rect({ x:0, y:0, w, h:top }, "#405465");
      for (const r of data.hud) s += rect(r, "#f5bd55");
      if (panel) s += rect(panel, "#225a78");
      if (panel) for (const r of data.hud) {
        const x = Math.max(r.x, panel.x), y = Math.max(r.y, panel.y);
        const hit = StoryHudOverlap.intersection(r, panel);
        if (hit.area) s += rect({ x, y, w:hit.w, h:hit.h }, "#e65f58");
      }
      if (data.foreground) {
        s += rect(data.foreground, "#73518d");
        if (panel) {
          const hit = StoryHudOverlap.intersection(data.foreground, panel);
          if (hit.area) s += rect({ x:Math.max(panel.x, data.foreground.x), y:Math.max(panel.y, data.foreground.y),
            w:hit.w, h:hit.h }, "#e65f58");
        }
      }
      svg.innerHTML = s;
    }
    draw("current", data.current);
    draw("proposed", data.proposed);
    const max = Math.max(...data.collisions.map(c => c.h && c.w ? c.h : 0));
    el("current-info").textContent = "Fishing overlap · " + max.toFixed(1) + " units · menu overlap " + data.covered.h.toFixed(1);
    el("proposed-info").textContent = data.deferred ? "Defer story · " + data.reason :
      "Panel height · " + data.proposed.h.toFixed(1) + " units";
    el("status").textContent = "Viewport " + w + " × " + h + " · scale " + data.scale.toFixed(3);
    el("coverage").textContent = data.foreground ? "Estimated menu coverage · " +
      data.details.map(d => d.name + " " + Math.round(d.coveredFraction * 100) + "%").join(" · ") : "No open menu.";
  }
  for (const id of ["device", "story", "phase", "context"]) el(id).addEventListener("input", render);
  render();
  let source = StoryHudOverlap.create("source"), exclusive = StoryHudOverlap.create("exclusive");
  function showStates() {
    const describe = s => {
      const p = StoryHudOverlap.presentation(s);
      return p.story + (p.line ? " · line " + p.line : "") + " · menu " + (p.menu || "closed");
    };
    el("source-state").textContent = "Source · " + describe(source);
    el("exclusive-state").textContent = "Proposal · " + describe(exclusive);
  }
  el("actions").addEventListener("click", event => {
    const action = event.target.dataset.action;
    if (!action) return;
    if (action === "reset") {
      source = StoryHudOverlap.create("source");
      exclusive = StoryHudOverlap.create("exclusive");
    } else {
      source = StoryHudOverlap.transition(source, action);
      exclusive = StoryHudOverlap.transition(exclusive, action);
    }
    showStates();
    el("trace").textContent = "Source · " + source.log.join(" → ") + " | Proposal · " + exclusive.log.join(" → ");
  });
  showStates();
})();
