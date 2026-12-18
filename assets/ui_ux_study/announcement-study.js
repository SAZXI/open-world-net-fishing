(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.AnnouncementStudy = api;
})(globalThis, function () {
  function initial(mode = "grouped") {
    if (!["grouped", "frequent"].includes(mode)) throw new RangeError("Unknown mode");
    return { mode, phase: "idle", percent: 0, status: "", alert: "", writes: [] };
  }
  function write(state, channel, message) {
    if (state[channel] === message) return state;
    return { ...state, [channel]: message, writes: [...state.writes, { channel, message }] };
  }
  function reduce(state, event) {
    switch (event.type) {
      case "reset": return initial(state.mode);
      case "mode": return initial(event.value);
      case "start":
        if (state.phase === "loading") return state;
        return write({ ...state, phase: "loading", percent: 0, alert: "" }, "status", "Preparing catch report.");
      case "advance": {
        if (state.phase !== "loading") return state;
        const percent = Math.min(100, state.percent + 25);
        let next = { ...state, percent, phase: percent === 100 ? "complete" : "loading" };
        if (percent === 100) return write(next, "status", "Catch report ready.");
        if (state.mode === "frequent" || percent === 50) {
          next = write(next, "status", `Catch report ${percent}% complete.`);
        }
        return next;
      }
      case "urgent":
        if (state.phase !== "loading") return state;
        return write(write({ ...state, phase: "interrupted" }, "status", ""), "alert",
          "Connection lost. Catch report could not be prepared. Start again.");
      default: throw new RangeError("Unknown event");
    }
  }
  return { initial, reduce };
});
