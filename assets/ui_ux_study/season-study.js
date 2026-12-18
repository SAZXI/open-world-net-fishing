(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.SeasonStudy = api;
})(globalThis, function () {
  const fixtures = {
    silver: { rank: "Silver 2", rp: 3500, floor: 3000, next: 4000, rule: "Auto and Challenge can earn RP.", recap: false },
    gold: { rank: "Gold 4", rp: 11999, floor: 10500, next: 12000, rule: "Use Challenge to advance beyond the Gold cap.", recap: false },
    platinum: { rank: "Platinum 1", rp: 12000, floor: 12000, next: 14000, rule: "Auto earns no RP here. Use Challenge to earn RP.",
      recap: { previous: "Diamond 1", finalRp: 20000, starting: "Platinum 1", startingRp: 12000 } },
  };
  function create(scenario = "silver") {
    if (!Object.hasOwn(fixtures, scenario)) throw new RangeError("Unknown scenario");
    return { scenario, phase: "loading", board: "loading", recap: "hidden" };
  }
  function transition(s, action) {
    switch (action.type) {
      case "reset": return create(action.scenario ?? s.scenario);
      case "load":
        if (s.phase !== "loading" || !["success", "failure"].includes(action.result)) return s;
        return action.result === "failure" ? { ...s, phase: "error", board: "unavailable" }
          : { ...s, phase: "ready", board: "loading", recap: fixtures[s.scenario].recap ? "review" : "hidden" };
      case "retry": return s.phase === "error" ? { ...s, phase: "loading", board: "loading" } : s;
      case "board":
        if (s.phase !== "ready" || !["empty", "populated", "unavailable"].includes(action.result)) return s;
        return { ...s, board: action.result };
      case "ack": return s.recap === "review" || s.recap === "error" ? { ...s, recap: "pending" } : s;
      case "ackResult":
        if (s.recap !== "pending" || !["success", "failure"].includes(action.result)) return s;
        return { ...s, recap: action.result === "success" ? "done" : "error" };
      default: return s;
    }
  }
  function view(s) {
    if (s.phase !== "ready") return { message: s.phase === "loading" ? "Loading season rank." : "Season rank is unavailable. Retry to load it.", rank: null };
    const rank = fixtures[s.scenario];
    return { message: "Season rank loaded.", rank: { ...rank, progress: (rank.rp - rank.floor) / (rank.next - rank.floor) },
      boardMessage: { loading: "Loading global standings.", empty: "No ranked catches recorded this month.",
        populated: "#1 Angler · 15,200 RP", unavailable: "Global standings are unavailable." }[s.board] };
  }
  return { create, transition, view };
});
