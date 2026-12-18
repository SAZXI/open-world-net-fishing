// Keyboard navigation for a horizontal tab list.
(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.PatternModel = api;
})(globalThis, function () {
  function tabDestination(current, key, count) {
    if (!Number.isInteger(count) || count < 1 || !Number.isInteger(current) || current < 0 || current >= count) {
      throw new RangeError("Invalid tab position.");
    }
    if (key === "ArrowRight") return (current + 1) % count;
    if (key === "ArrowLeft") return (current + count - 1) % count;
    if (key === "Home") return 0;
    if (key === "End") return count - 1;
    return null;
  }
  return { tabDestination };
});
