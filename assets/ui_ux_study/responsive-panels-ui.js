(() => {
  const el = id => document.getElementById(id);
  function render() {
    const [width, height] = el("viewport").value.split(",").map(Number);
    const top = Math.max(0, Math.min(80, Number(el("top").value) || 0));
    const bottom = Math.max(0, Math.min(80, Number(el("bottom").value) || 0));
    const id = el("panel").value;
    const data = ResponsivePanels.layout(id, width, height, { top, bottom, left: 0, right: 0 });
    function draw(name, panel, close, inset) {
      const svg = el(name);
      svg.setAttribute("viewBox", "0 0 " + width + " " + height);
      const rect = (x, y, w, h, color, radius = 0) =>
        '<rect x="' + x + '" y="' + y + '" width="' + w + '" height="' + h + '" rx="' + radius + '" fill="' + color + '"/>';
      let content = rect(0, 0, width, height, "#397f96") +
        rect(0, 0, width, top, "#405465") + rect(0, height - bottom, width, bottom, "#405465");
      if (panel) {
        content += rect(panel.x, panel.y, panel.w, panel.h, "#193445", 12);
        content += rect(panel.x + panel.w - inset - close, panel.y + inset, close, close, "#f5bd55", 5);
      }
      svg.innerHTML = content;
    }
    draw("current", data.current, data.close, 14 * data.scale);
    draw("proposed", data.proposed, 44, 12);
    const size = p => p.w.toFixed(1) + " × " + p.h.toFixed(1);
    el("current-info").textContent = size(data.current) + " · close " + data.close.toFixed(1) + " · scale " + data.scale.toFixed(3);
    el("proposed-info").textContent = data.proposed ? size(data.proposed) + " · close 44" + (data.scrollBody ? " · scrolling body" : "") : "Insufficient space";
    el("panel-status").textContent = "Estimated source overflow per edge · horizontal " + data.overflow.x.toFixed(1) +
      " · vertical " + data.overflow.y.toFixed(1) + " units.";
  }
  for (const id of ["panel", "viewport", "top", "bottom"]) el(id).addEventListener("input", render);
  render();
})();
