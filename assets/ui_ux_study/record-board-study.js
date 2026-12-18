(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.RecordBoardStudy = api;
})(globalThis, function () {
  const tabs = ["Mine", "Server", "Season"];
  const samples = {
    Mine: [["Fishing license", "Level 1 · Deckhand"], ["Fish collection", "12 / 65 species"], ["Heaviest catch", "8.25 kg · River trout"]],
    Server: [["Heaviest catch", "Ari · 9.40 kg"], ["Best value catch", "Sam · 620 coins"], ["Top collector", "Ari · 18 / 65 species"]],
    Season: [["Current division", "Bronze 1"], ["Rank progress", "240 / 500 RP"], ["Season peak", "Bronze 2"]],
  };
  const thresholds = [["Silver", 2000], ["Gold", 6000], ["Platinum", 12000], ["Diamond", 20000], ["Master", 32000]];
  function initial() {
    return { tab: "Mine", panels: Object.fromEntries(tabs.map(tab => [tab, { phase: "idle", rows: null, request: 0 }])) };
  }
  function reduce(state, event) {
    if (event.type === "tab") {
      if (!tabs.includes(event.tab)) throw new RangeError("Unknown tab");
      return { ...state, tab: event.tab };
    }
    if (!["request", "response"].includes(event.type) || !tabs.includes(event.tab)) throw new RangeError("Invalid event");
    const panel = state.panels[event.tab];
    let next;
    if (event.type === "request") {
      next = { ...panel, phase: "loading", request: panel.request + 1 };
    } else {
      if (panel.phase !== "loading" || event.request !== panel.request) return state;
      if (!["success", "empty", "error"].includes(event.outcome)) throw new RangeError("Invalid outcome");
      next = event.outcome === "error" ? { ...panel, phase: "error" }
        : { ...panel, phase: "ready", rows: event.outcome === "empty" ? [] : samples[event.tab].map(row => [...row]) };
    }
    return { ...state, panels: { ...state.panels, [event.tab]: next } };
  }
  function message(panel) {
    if (panel.phase === "idle") return "Choose a board to load.";
    if (panel.phase === "loading") return panel.rows ? "Refreshing · showing previous results." : "Loading records…";
    if (panel.phase === "error") return panel.rows ? "Refresh failed · showing previous results. Try again." : "Records could not be loaded. Try again.";
    return panel.rows.length ? "Records up to date." : "No records available for this board yet.";
  }
  function tabDestination(index, key, orientation) {
    if (!Number.isInteger(index) || index < 0 || index >= tabs.length || !["horizontal", "vertical"].includes(orientation)) {
      throw new RangeError("Invalid tab position");
    }
    if (key === "Home") return 0;
    if (key === "End") return tabs.length - 1;
    const forward = orientation === "vertical" ? "ArrowDown" : "ArrowRight";
    const backward = orientation === "vertical" ? "ArrowUp" : "ArrowLeft";
    if (key === forward) return (index + 1) % tabs.length;
    if (key === backward) return (index + tabs.length - 1) % tabs.length;
    return null;
  }
  return { initial, reduce, message, tabDestination, thresholds: thresholds.map(row => [...row]) };
});
