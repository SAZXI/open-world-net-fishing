(function (root, factory) {
  if (typeof module === "object" && module.exports) module.exports = factory;
  else factory(root.PhotoStudy, document);
})(globalThis, function (model, doc) {
  const el = id => doc.getElementById(id);
  let state = model.initial();
  function draw() {
    el("layout").value = state.layout;
    el("input-mode").value = state.input;
    const labels = model.labels(state);
    for (const id of ["enter", "hide", "exit"]) el(id).textContent = labels[id];
    el("scene").dataset.layout = state.layout;
    el("scene-image").style.transform = "scale(" + model.zoom(state.fov) / model.zoom(85) + ")";
    el("reset-fov").textContent = state.layout === "source" ? "FOV " + state.fov + "°" : "Reset FOV";
    el("toolbar").hidden = !state.active || state.hidden;
    el("enter").hidden = state.active;
    el("restore").hidden = !state.active || !state.hidden;
    el("minus").disabled = state.fov <= 50;
    el("plus").disabled = state.fov >= 85;
    el("photo-status").textContent = (state.active ? state.hidden ? "Controls hidden" : "Photo mode active" : "Photo mode off") +
      " · FOV " + state.fov + "°";
  }
  function send(action) {
    const previous = state;
    state = model.transition(state, action);
    draw();
    if (!previous.active && state.active) el("minus").focus();
    else if (previous.active && !state.active) el("enter").focus();
    else if (!previous.hidden && state.hidden) el("restore").focus();
    else if (previous.hidden && !state.hidden) el("hide").focus();
  }
  for (const [id, action] of Object.entries({
    enter: { type: "enter" }, exit: { type: "exit" }, hide: { type: "hide" },
    restore: { type: "restore" }, reset: { type: "reset" }, "reset-fov": { type: "resetFov" },
    minus: { type: "step", value: -5 }, plus: { type: "step", value: 5 },
  })) el(id).addEventListener("click", () => send(action));
  el("layout").addEventListener("change", () => send({ type: "layout", value: el("layout").value }));
  el("input-mode").addEventListener("change", () => send({ type: "input", value: el("input-mode").value }));
  el("scene-image").addEventListener("click", () => {
    if (state.layout === "source" && state.hidden) send({ type: "restore" });
  });
  doc.addEventListener("keydown", event => {
    if (event.target?.matches("input, select, textarea, [contenteditable]") || event.altKey || event.ctrlKey || event.metaKey) return;
    if (event.key === "Escape" && state.active) { event.preventDefault(); send({ type: "exit" }); }
    else if (event.key.toLowerCase() === "p") {
      event.preventDefault(); send({ type: state.active ? "exit" : "enter" });
    }
    else if (event.key.toLowerCase() === "h" && state.active) {
      event.preventDefault(); send({ type: state.hidden ? "restore" : "hide" });
    }
  });
  draw();
});
