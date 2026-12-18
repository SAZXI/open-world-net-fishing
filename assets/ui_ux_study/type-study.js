(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else {
    root.TypeStudy = api;
    api.init(document);
  }
})(globalThis, function () {
  const faces = {
    sans: "system-ui, sans-serif",
    serif: "Georgia, serif",
    mono: "ui-monospace, monospace",
  };
  function settings(face, size, width, leading) {
    const values = [Number(size), Number(width), Number(leading)];
    if (!Object.hasOwn(faces, face) || !values.every(Number.isFinite) ||
        values[0] < 14 || values[0] > 32 || values[1] < 25 || values[1] > 85 ||
        values[2] < 1.1 || values[2] > 2) throw new RangeError("Invalid typography setting.");
    return { font: faces[face], size: values[0], width: values[1], leading: values[2] };
  }
  function init(doc) {
    const el = id => doc.getElementById(id);
    const inputs = ["type-face", "type-size", "type-width", "type-leading"].map(el);
    function update() {
      const s = settings(...inputs.map(input => input.value));
      const style = el("adjustable-copy").style;
      style.setProperty("--sample-font", s.font);
      style.setProperty("--sample-size", s.size + "px");
      style.setProperty("--sample-width", s.width + "ch");
      style.setProperty("--sample-leading", String(s.leading));
      el("size-value").textContent = s.size + " px";
      el("width-value").textContent = s.width + " ch";
      el("leading-value").textContent = String(s.leading);
      inputs[1].setAttribute("aria-valuetext", s.size + " pixels");
      inputs[2].setAttribute("aria-valuetext", s.width + " character units");
      inputs[3].setAttribute("aria-valuetext", s.leading + " times the text size");
      el("sample-settings").textContent = s.size + " px · " + s.width + " ch · " + s.leading + " line height";
    }
    inputs.forEach(input => input.addEventListener("input", update));
    el("type-reset").addEventListener("click", () => {
      ["sans", "18", "60", "1.5"].forEach((value, index) => { inputs[index].value = value; });
      update();
    });
    update();
  }
  return { settings, init };
});
