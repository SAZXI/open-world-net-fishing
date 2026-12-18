(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.ShopStudy = api;
})(globalThis, function () {
  // Fictional service and client state. No platform purchases are made.
  function initial() {
    const server = { coins: 9000, owned: [], equipped: null };
    return { server, view: { ...server }, phase: "idle", item: "coral", message: "Choose an item." };
  }
  const items = {
    coral: { name: "Coral Weave Net", currency: "Coins", price: 12500 },
    gold: { name: "Lantern Gold Net", currency: "Robux", price: 149 }
  };
  function update(s, action) {
    const item = items[s.item];
    switch (action.type) {
      case "select":
        if (s.phase !== "idle" || !Object.hasOwn(items, action.item)) return s;
        return { ...s, item: action.item, message: "Item selected." };
      case "earn":
        if (s.phase !== "idle") return s;
        {
          const server = { ...s.server, coins: s.server.coins + 4000 };
          return { ...s, server, view: { ...server }, message: "Practice coins added." };
        }
      case "buy":
        if (s.phase !== "idle") return s;
        if (s.server.owned.includes(s.item)) return { ...s, message: "Already owned." };
        if (item.currency === "Coins" && s.server.coins < item.price)
          return { ...s, message: "Not enough coins." };
        return { ...s, phase: item.currency === "Coins" ? "pending" : "prompt",
          message: item.currency === "Coins" ? "Purchase pending." : "Simulated platform prompt open." };
      case "deliver": {
        if (s.phase !== "pending") return s;
        if (action.outcome === "reject") return { ...s, phase: "idle", message: "Purchase rejected. Balance unchanged." };
        if (!["success", "lost"].includes(action.outcome)) throw new RangeError("Unknown outcome");
        const server = { coins: s.server.coins - item.price,
          owned: [...s.server.owned, s.item], equipped: s.item };
        return { ...s, server, view: action.outcome === "lost" ? s.view : { ...server },
          phase: action.outcome === "lost" ? "unknown" : "idle",
          message: action.outcome === "lost" ? "Outcome unknown. Check ownership." : "Purchased and equipped." };
      }
      case "prompt-cancel":
        return s.phase === "prompt" ? { ...s, phase: "idle", message: "Platform prompt cancelled." } : s;
      case "prompt-complete":
        if (s.phase !== "prompt") return s;
        return { ...s, server: { ...s.server, owned: [...s.server.owned, s.item] },
          phase: "unknown", message: "Prompt closed. Check ownership." };
      case "check":
        if (s.phase !== "unknown") return s;
        return { ...s, view: { ...s.server }, phase: "idle", message: s.server.owned.includes(s.item)
          ? "Ownership confirmed." : "Item not owned. You can try again." };
      case "equip":
        if (s.phase !== "idle" || !s.server.owned.includes(s.item)) return s;
        {
          const server = { ...s.server, equipped: s.item };
          return { ...s, server, view: { ...server }, message: "Equipped." };
        }
      default: throw new RangeError("Unknown action");
    }
  }
  return { initial, items, update };
});
