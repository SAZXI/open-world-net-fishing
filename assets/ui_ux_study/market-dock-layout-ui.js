(() => {
  const el = id => document.getElementById(id);
  function render() {
    const [w, h] = el("viewport").value.split(",").map(Number);
    const top = Math.max(0, Math.min(100, Number(el("top").value) || 0));
    const data = MarketDockLayout.layout(el("screen").value, w, h, top);
    const rect = (r, fill, radius = 0) => '<rect x="' + r.x + '" y="' + r.y + '" width="' + r.w +
      '" height="' + r.h + '" rx="' + radius + '" fill="' + fill + '"/>';
    function draw(id, panel, controls, body) {
      const svg = el(id);
      svg.setAttribute("viewBox", "0 0 " + w + " " + h);
      let markup = rect({ x:0, y:0, w, h }, "#397f96") + rect({ x:0, y:0, w, h:top }, "#405465");
      if (panel) {
        markup += rect(panel, "#193445", 10);
        if (body) markup += rect(body, "#286574", 5);
        for (const c of controls) markup += rect(c, "#f5bd55", 4);
      }
      svg.innerHTML = markup;
    }
    draw("source", data.current, data.currentControls);
    const p = data.proposed;
    draw("proposal", p && p.panel, p ? [p.close, ...p.tabs] : [], p && p.body);
    const min = Math.min(...data.currentControls.map(c => Math.min(c.w, c.h)));
    el("source-info").textContent = "Smallest header target · " + min.toFixed(1) + " units";
    el("proposal-info").textContent = p ? "Header targets · at least 44 units" : "Insufficient space for this arrangement";
    el("layout-status").textContent = "Viewport " + w + " × " + h + " · source scale " + data.scale.toFixed(3);
  }
  el("viewport").addEventListener("change", () => {
    el("top").value = el("viewport").value.split(",")[2];
    render();
  });
  for (const id of ["screen", "top"]) el(id).addEventListener("input", render);
  render();
})();
