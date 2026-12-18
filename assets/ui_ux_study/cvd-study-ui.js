(function () {
  const statuses = [
    { name: "Ready", color: "#2ca969", shape: "ready" },
    { name: "Waiting", color: "#e6b840", shape: "waiting" },
    { name: "Failed", color: "#dc4646", shape: "failed" },
  ];
  const select = document.getElementById("cvd-type");
  const colors = document.getElementById("cvd-colors"), labels = document.getElementById("cvd-labels");
  function render() {
    colors.replaceChildren();
    labels.replaceChildren();
    statuses.forEach((status, i) => {
      const bg = CvdModel.simulate(status.color, select.value);
      const ink = ColorModel.contrast("#000", bg) >= ColorModel.contrast("#fff", bg) ? "#000" : "#fff";
      const chip = document.createElement("div");
      chip.className = "cvd-chip";
      chip.style.backgroundColor = bg;
      chip.style.color = ink;
      chip.textContent = `Sample ${i + 1}`;
      colors.append(chip);
      const labeled = document.createElement("div"), shape = document.createElement("span");
      labeled.className = "cvd-chip";
      labeled.style.backgroundColor = bg;
      labeled.style.color = ink;
      shape.className = "cvd-shape " + status.shape;
      shape.setAttribute("aria-hidden", "true");
      labeled.append(shape, document.createTextNode(status.name));
      labels.append(labeled);
    });
  }
  select.addEventListener("change", render);
  render();
})();
