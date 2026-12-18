(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.PhotoStudy = api;
})(globalThis, function () {
  const initial = () => ({ active: false, hidden: false, fov: 70, entryFov: 70, layout: "proposal", input: "touch", entryInput: "touch" });
  function transition(state, action) {
    if (action.type === "reset") return initial();
    if (action.type === "layout" && ["source", "proposal"].includes(action.value)) return { ...state, layout: action.value };
    if (action.type === "input" && ["touch", "keyboard", "gamepad"].includes(action.value)) return { ...state, input: action.value };
    if (action.type === "enter" && !state.active) return { ...state, active: true, hidden: false, entryFov: state.fov, entryInput: state.input };
    if (!state.active) return state;
    if (action.type === "exit") return { ...state, active: false, hidden: false, fov: state.entryFov };
    if (action.type === "hide") return { ...state, hidden: true };
    if (action.type === "restore") return { ...state, hidden: false };
    if (state.hidden) return state;
    if (action.type === "resetFov") return { ...state, fov: state.entryFov };
    if (action.type === "step" && [-5, 5].includes(action.value)) {
      return { ...state, fov: Math.max(50, Math.min(85, state.fov + action.value)) };
    }
    return state;
  }
  function zoom(fov) {
    if (!Number.isFinite(fov) || fov < 50 || fov > 85) throw new RangeError("FOV must be between 50 and 85 degrees.");
    return Math.tan(70 * Math.PI / 360) / Math.tan(fov * Math.PI / 360);
  }
  function labels(state) {
    const hint = (text, key, input) => input === "keyboard" ? text + " [" + key + "]" : text;
    if (state.layout === "source") {
      // Simulate the pill and exit being built with touch, then Hide Bar being labeled on entry.
      return { enter: "Photo", hide: hint("Hide Bar", "H", state.entryInput), exit: "Exit" };
    }
    return { enter: hint("Photo", "P", state.input), hide: hint("Hide Bar", "H", state.input), exit: hint("Exit", "P", state.input) };
  }
  return { initial, transition, zoom, labels };
});
