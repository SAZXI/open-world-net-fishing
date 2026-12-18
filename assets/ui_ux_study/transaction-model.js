(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.TransactionModel = api;
})(globalThis, function () {
  // In-memory teaching server. A key is bound to one immutable sale request.
  function createServer() {
    return {
      fish: [{ id: "minnow", price: 120 }, { id: "ray", price: 920 }],
      coins: 500,
      receipts: {},
      rejections: {},
    };
  }
  function sell(server, key, ids) {
    if (typeof key !== "string" || !key || !Array.isArray(ids) || !ids.length ||
        ids.some(id => typeof id !== "string") || new Set(ids).size !== ids.length) {
      throw new Error("Invalid sale request");
    }
    const signature = JSON.stringify([...ids].sort());
    if (Object.hasOwn(server.rejections, key)) throw new Error("Sale was rejected");
    if (Object.hasOwn(server.receipts, key)) {
      const receipt = server.receipts[key];
      if (receipt.signature !== signature) throw new Error("Request key reused for another sale");
      return { server, receipt };
    }
    const fish = ids.map(id => server.fish.find(item => item.id === id));
    if (fish.some(item => !item)) throw new Error("Fish unavailable");
    const amount = fish.reduce((sum, item) => sum + item.price, 0);
    const receipt = { key, signature, count: fish.length, amount };
    return {
      receipt,
      server: {
        fish: server.fish.filter(item => !ids.includes(item.id)),
        coins: server.coins + amount,
        receipts: { ...server.receipts, [key]: receipt },
        rejections: server.rejections,
      },
    };
  }
  function create() {
    return { server: createServer(), phase: "ready", request: null, sequence: 0, receipt: null, delayed: [] };
  }
  function transition(state, action) {
    if (action.type === "reset") return create();
    if (action.type === "deliver_late" && state.delayed.length) {
      const [request, ...delayed] = state.delayed;
      const server = Object.hasOwn(state.server.rejections, request.key)
        ? state.server : sell(state.server, request.key, request.ids).server;
      // A late server commit does not tell the client its outcome.
      return { ...state, server, delayed };
    }
    if (action.type === "begin" && state.phase === "ready") {
      const ids = action.ids;
      if (!Array.isArray(ids) || !ids.length || new Set(ids).size !== ids.length ||
          ids.some(id => !state.server.fish.some(fish => fish.id === id))) return state;
      const sequence = state.sequence + 1;
      return { ...state, sequence, phase: "pending", request: { key: `sale-${sequence}`, ids: [...ids] } };
    }
    if (action.type === "deliver" && state.phase === "pending") {
      if (action.mode === "request_lost") return { ...state, phase: "uncertain" };
      if (action.mode === "request_delayed") {
        const delayed = state.delayed.some(r => r.key === state.request.key)
          ? state.delayed : [...state.delayed, state.request];
        return { ...state, phase: "uncertain", delayed };
      }
      const existing = state.server.receipts[state.request.key];
      if (existing && ["success", "too_far", "response_lost"].includes(action.mode)) {
        return { ...state, phase: action.mode === "response_lost" ? "uncertain" : "confirmed",
          receipt: action.mode === "response_lost" ? null : existing };
      }
      if (action.mode === "too_far") {
        const server = { ...state.server, rejections: {
          ...state.server.rejections, [state.request.key]: "distance"
        } };
        return { ...state, server, phase: "rejected", reason: "distance" };
      }
      if (!["success", "response_lost"].includes(action.mode)) return state;
      const result = sell(state.server, state.request.key, state.request.ids);
      return {
        ...state, server: result.server,
        phase: action.mode === "response_lost" ? "uncertain" : "confirmed",
        receipt: action.mode === "response_lost" ? null : result.receipt,
      };
    }
    if (action.type === "retry" && state.phase === "uncertain") {
      return { ...state, phase: "pending" };
    }
    if (action.type === "check" && state.phase === "uncertain") {
      const receipt = state.server.receipts[state.request.key];
      return receipt
        ? { ...state, phase: "confirmed", receipt }
        : { ...state, phase: "not_found" };
    }
    if (action.type === "retry" && state.phase === "not_found") {
      return { ...state, phase: "pending" };
    }
    if (action.type === "continue" && ["rejected", "confirmed"].includes(state.phase)) {
      return { ...state, phase: "ready", request: null, receipt: null, reason: null };
    }
    return state;
  }
  function message(state) {
    if (state.phase === "pending") return "Sale in progress. Please wait.";
    if (state.phase === "uncertain") return "We couldn’t confirm the sale. Check its status or retry the same sale.";
    if (state.phase === "not_found") return "No sale was found yet. The request may still arrive. Retry the same sale.";
    if (state.phase === "confirmed") return `Sale confirmed. ${state.receipt.count} fish sold for ${state.receipt.amount} coins.`;
    if (state.phase === "rejected") return "Sale rejected. Move closer to the buyer, then try again. Your selection is preserved.";
    return "Choose fish and start a practice sale.";
  }
  return { createServer, sell, create, transition, message };
});
