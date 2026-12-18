(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.LicenseStudy = api;
})(globalThis, function () {
  // Fictional practice data. This model does not contact a game or account.
  function initial(long = false) {
    return { level: 10, xp: 120, nextXp: 240, catches: 120, rebirths: 0,
      coins: 500, rank: long ? "International Coastal Fishing Specialist" : "Coastal Scout",
      nextRank: "Coastal Specialist", nextRankLevel: 12, long,
      open: false, confirming: false, message: "" };
  }
  function lowerRank(s, level) {
    return { ...s, level, xp: 0, rank: s.long ? "International Fishing Apprentice" : "Deckhand",
      nextRank: s.long ? "International Coastal Fishing Specialist" : "Coastal Scout", nextRankLevel: 10 };
  }
  function eligible(s) { return s.level >= 10 && s.catches >= 120; }
  function update(s, action) {
    switch (action) {
      case "open": return { ...s, open: true };
      case "close": return { ...s, open: false, confirming: false };
      case "request":
        return s.open && eligible(s) ? { ...s, confirming: true } : s;
      case "cancel": return { ...s, confirming: false };
      case "confirm":
        if (!s.open || !s.confirming || !eligible(s)) return s;
        return { ...lowerRank(s, 1), coins: 0, rebirths: s.rebirths + 1,
          confirming: false, message: "Practice rebirth complete. Coins and level reset." };
      default: throw new RangeError("Unknown action");
    }
  }
  return { initial, lowerRank, eligible, update };
});
