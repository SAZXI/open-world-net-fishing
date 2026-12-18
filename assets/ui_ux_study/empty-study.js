(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.EmptyStudy = api;
})(globalThis, function () {
  function initial() {
    return { phase: "idle", query: "", items: [], request: 0, outcome: "success" };
  }
  function reduce(state, event) {
    switch (event.type) {
      case "query":
        return { ...state, query: String(event.value) };
      case "request":
        if (!["success", "error", "forbidden"].includes(event.outcome)) throw new RangeError("Unknown outcome");
        return { ...state, phase: "loading", items: [], request: state.request + 1, outcome: event.outcome };
      case "response":
        if (state.phase !== "loading" || event.request !== state.request) return state;
        if (state.outcome !== "success") return { ...state, phase: state.outcome, items: [] };
        if (!Array.isArray(event.items)) throw new RangeError("Expected items");
        return { ...state, phase: "ready", items: [...event.items] };
      case "clear":
        return { ...state, query: "" };
      default:
        throw new RangeError("Unknown event");
    }
  }
  function view(state) {
    if (state.phase === "idle") return { kind: "idle", action: "load", items: [] };
    if (state.phase === "loading") return { kind: "loading", action: null, items: [] };
    if (state.phase === "error") return { kind: "error", action: "retry", items: [] };
    if (state.phase === "forbidden") return { kind: "forbidden", action: "access", items: [] };
    if (!state.items.length) return { kind: "empty", action: "browse", items: [] };
    const query = state.query.trim().toLocaleLowerCase("en");
    const items = state.items.filter(name => name.toLocaleLowerCase("en").includes(query));
    return items.length ? { kind: "results", action: null, items } : { kind: "no-match", action: "clear", items: [] };
  }
  return { initial, reduce, view };
});
