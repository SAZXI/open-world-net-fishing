// Fictional collection for information-architecture practice.
(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.CollectionModel = api;
})(globalThis, function () {
  const entries = [
    { name: "Silver Minnow", zone: "Sunny Island", rarity: "Common", discovered: true },
    { name: "Harbor Perch", zone: "Lantern Harbor", rarity: "Common", discovered: true },
    { name: "Reef Butterfly", zone: "Driftshore", rarity: "Uncommon", discovered: false },
    { name: "Blue Runner", zone: "Bluewide", rarity: "Uncommon", discovered: true },
    { name: "Lantern Eel", zone: "Lantern Harbor", rarity: "Rare", discovered: false },
    { name: "Spotted Ray", zone: "Deep Reef", rarity: "Rare", discovered: true },
    { name: "Cove Goby", zone: "Sunny Island", rarity: "Common", discovered: false },
    { name: "Silver Mackerel", zone: "Bluewide", rarity: "Uncommon", discovered: true },
    { name: "Deep Lanternfish", zone: "Sunken Reach", rarity: "Rare", discovered: false },
    { name: "Reef Snapper", zone: "Deep Reef", rarity: "Uncommon", discovered: true },
    { name: "Driftshore Darter", zone: "Driftshore", rarity: "Common", discovered: true },
    { name: "Sunken Ray", zone: "Sunken Reach", rarity: "Rare", discovered: false },
  ];
  const normalize = s => String(s).normalize("NFKD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim();
  function filter(items, options = {}) {
    const query = normalize(options.query || "");
    return items.filter(item =>
      (!query || normalize(item.name).includes(query)) &&
      (!options.zone || options.zone === "All" || item.zone === options.zone) &&
      (!options.rarity || options.rarity === "All" || item.rarity === options.rarity) &&
      (!options.status || options.status === "All" ||
        (options.status === "Discovered" ? item.discovered : options.status === "Undiscovered" && !item.discovered))
    ).sort((a, b) => a.name.localeCompare(b.name, "en"));
  }
  return { entries, filter };
});
