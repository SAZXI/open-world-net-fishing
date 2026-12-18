// Standalone practice model. No Roblox services or production data.
(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.MarketModel = api;
})(globalThis, function () {
  const initialFish = () => [
    { id: "minnow", name: "Silver Minnow", weight: 0.4, price: 120 },
    { id: "perch", name: "Harbor Perch", weight: 1.8, price: 360 },
    { id: "ray", name: "Spotted Ray", weight: 4.2, price: 920 },
  ];
  function createState() {
    return { fish: initialFish(), selected: [], coins: 500, pending: null, pendingAll: false, message: "Select fish to sell." };
  }
  function focusAfterSale(fish, selected, previousIndex) {
    const retained = fish.find(item => selected.includes(item.id));
    if (retained) return retained.id;
    if (!fish.length) return null;
    const index = Math.max(0, Math.min(previousIndex, fish.length - 1));
    return fish[index].id;
  }
  function transition(state, action) {
    if (action.type === "reset") return createState();
    if (action.type === "select") {
      if (state.pending || !state.fish.some(f => f.id === action.id)) return state;
      const selected = new Set(state.selected);
      if (action.checked) selected.add(action.id);
      else selected.delete(action.id);
      return { ...state, selected: [...selected], message: "Selection updated." };
    }
    if (action.type === "begin" || action.type === "beginAll") {
      if (state.pending) return state;
      const ids = action.type === "beginAll"
        ? state.fish.map(f => f.id)
        : state.selected.filter(id => state.fish.some(f => f.id === id));
      if (!ids.length) return state;
      return { ...state, pending: ids, pendingAll: action.type === "beginAll", message: "Sale pending." };
    }
    if (action.type === "resolve") {
      if (!state.pending) return state;
      if (!action.ok) return {
        ...state,
        pending: null,
        pendingAll: false,
        message: state.pendingAll
          ? "Sell all failed. Your previous selection is unchanged. Choose Sell all to try again."
          : "Sale failed. Your fish are still in the bag. Try again.",
      };
      const sold = state.fish.filter(f => state.pending.includes(f.id));
      const amount = sold.reduce((sum, f) => sum + f.price, 0);
      return {
        ...state,
        fish: state.fish.filter(f => !state.pending.includes(f.id)),
        selected: [],
        coins: state.coins + amount,
        pending: null,
        pendingAll: false,
        message: `Sold ${sold.length} fish for ${amount} coins.`,
      };
    }
    return state;
  }
  return { createState, transition, focusAfterSale };
});
