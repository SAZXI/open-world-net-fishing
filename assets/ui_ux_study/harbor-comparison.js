(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.HarborComparison = api;
})(globalThis, function () {
  const stations = [
    { name: "East Pier", morning: [12, 8], evening: [18, 12] },
    { name: "North Cove", morning: [0, 4], evening: [null, null] },
    { name: "South Dock", morning: [9, 11], evening: [14, 9] },
    { name: "West Harbor", morning: [16, 7], evening: [10, 6] },
  ];
  function order(rows, key, direction) {
    const keys = ["name", "morning", "evening"];
    if (!keys.includes(key) || !["ascending", "descending"].includes(direction)) {
      throw new RangeError("Choose a supported column and direction.");
    }
    const value = row => key === "name" ? row.name :
      row[key].some(n => n === null) ? null : row[key][0] + row[key][1];
    return [...rows].sort((a, b) => {
      const x = value(a), y = value(b);
      if (x === null || y === null) {
        if (x !== y) return x === null ? 1 : -1;
      } else {
        const diff = typeof x === "string" ? x.localeCompare(y) : x - y;
        if (diff) return diff * (direction === "ascending" ? 1 : -1);
      }
      return a.name.localeCompare(b.name);
    });
  }
  function display(value) {
    return value === null ? "No report" : String(value);
  }
  return { stations, order, display };
});
