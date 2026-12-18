(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else api.init(document);
})(globalThis, function () {
  const pairs = [[35, 65], [45, 70], [20, 75], [55, 80]];
  function plotSettings(height, interval) {
    height = Number(height);
    interval = Number(interval);
    if (![40, 80, 160, 320].includes(height) || ![10, 20, 50, 100].includes(interval)) {
      throw new RangeError("Unsupported chart settings.");
    }
    return { height, interval, grid: Array.from({ length: 100 / interval + 1 }, (_, i) => i * interval) };
  }
  function score(pair, estimate) {
    if (!Array.isArray(pair) || pair.length !== 2 || !pair.every(v => Number.isFinite(v) && v >= 0 && v <= 100) ||
        !Number.isInteger(estimate) || estimate < 0 || estimate > 100) {
      throw new RangeError("Enter a whole number from 0 to 100.");
    }
    const difference = Math.abs(pair[1] - pair[0]);
    return { difference, error: Math.abs(estimate - difference) };
  }
  function init(doc) {
    const el = id => doc.getElementById(id);
    const svg = el("perception-plot");
    const ns = "http://www.w3.org/2000/svg";
    let index = 0;
    function draw() {
      const { height, grid } = plotSettings(el("plot-height").value, el("grid-interval").value);
      const top = 18, bottom = top + height;
      const y = value => bottom - height * value / 100;
      svg.setAttribute("viewBox", "0 0 320 " + (height + 44));
      svg.replaceChildren();
      function shape(tag, attrs, label) {
        const node = doc.createElementNS(ns, tag);
        Object.entries(attrs).forEach(([key, value]) => node.setAttribute(key, String(value)));
        if (label !== undefined) node.textContent = label;
        svg.appendChild(node);
      }
      grid.forEach(value => shape("line", { x1: 42, x2: 304, y1: y(value), y2: y(value), class: "gridline" }));
      shape("text", { x: 35, y: top + 4, "text-anchor": "end" }, "100");
      shape("text", { x: 35, y: bottom + 4, "text-anchor": "end" }, "0");
      pairs[index].forEach((value, i) => {
        const x = 88 + i * 120;
        shape("rect", { x, y: y(value), width: 42, height: bottom - y(value), class: "plot-bar" });
        shape("text", { x: x + 21, y: bottom + 19, "text-anchor": "middle" }, i ? "B" : "A");
      });
      el("exact-values").textContent = "A is " + pairs[index][0] + " and B is " + pairs[index][1] + ".";
    }
    ["plot-height", "grid-interval"].forEach(id => el(id).addEventListener("change", draw));
    el("estimate-form").addEventListener("submit", event => {
      event.preventDefault();
      const raw = el("estimate").value;
      if (raw === "") return;
      const result = score(pairs[index], Number(raw));
      el("estimate-feedback").textContent = "Actual difference " + result.difference + " units. Absolute error " + result.error + " units.";
    });
    el("next-trial").addEventListener("click", () => {
      index = (index + 1) % pairs.length;
      el("estimate").value = "";
      el("estimate-feedback").textContent = "New pair displayed.";
      draw();
    });
    draw();
  }
  return { plotSettings, score, init };
});
