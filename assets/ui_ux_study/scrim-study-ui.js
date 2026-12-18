(function () {
  const scenes = [
    { name: "Deep water", color: "#16465c" },
    { name: "Bright sky", color: "#bce6f5" },
    { name: "Sand", color: "#e6ce9b" },
    { name: "Night", color: "#101824" },
  ];
  const el = id => document.getElementById(id);
  const controls = ["scrim-text", "scrim-color", "scrim-opacity", "scrim-threshold", "scrim-space"];
  const cards = scenes.map(scene => {
    const figure = document.createElement("figure");
    figure.className = "scrim-scene";
    const preview = document.createElement("div"), layer = document.createElement("div");
    const text = document.createElement("span"), caption = document.createElement("figcaption");
    preview.className = "scrim-preview";
    layer.className = "scrim-layer";
    preview.style.backgroundColor = scene.color;
    text.textContent = "Net ready";
    preview.append(layer, text);
    figure.append(preview, caption);
    el("scrim-scenes").append(figure);
    return { layer, text, caption };
  });
  let suggestion = null;
  function render() {
    const text = el("scrim-text").value, scrim = el("scrim-color").value;
    const step = Number(el("scrim-opacity").value), threshold = Number(el("scrim-threshold").value);
    const space = el("scrim-space").value;
    const result = ScrimModel.review(text, scrim, scenes.map(s => s.color), step / 255, threshold, space);
    cards.forEach((card, i) => {
      card.layer.style.backgroundColor = result.samples[i].surface;
      card.text.style.color = text;
      const ratio = result.samples[i].ratio;
      card.caption.textContent = `${scenes[i].name} · ${ratio.toFixed(2)}:1 · ${ratio >= threshold ? "Pass" : "Below target"}`;
    });
    suggestion = ScrimModel.minimumOpacity(text, scrim, scenes.map(s => s.color), threshold, space);
    el("scrim-result").textContent = `Opacity ${(100 * step / 255).toFixed(1)}% · Worst sample ${result.worst.toFixed(2)}:1 · ${result.passes ? "Pass" : "Below target"}`;
    el("scrim-suggest").disabled = suggestion === null;
    el("scrim-suggest").textContent = suggestion === null ? "No passing opacity for these colors"
      : `Use minimum passing opacity · ${(100 * suggestion / 255).toFixed(1)}%`;
  }
  controls.forEach(id => el(id).addEventListener("input", render));
  el("scrim-suggest").addEventListener("click", () => {
    if (suggestion !== null) { el("scrim-opacity").value = String(suggestion); render(); }
  });
  render();
})();
