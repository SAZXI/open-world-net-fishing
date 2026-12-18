(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.SpatialFocus = api;
})(globalThis, function () {
  const directions = {
    ArrowRight: [1, 0], ArrowLeft: [-1, 0],
    ArrowDown: [0, 1], ArrowUp: [0, -1],
  };
  function destination(items, currentId, direction) {
    const vector = Object.hasOwn(directions, direction) ? directions[direction] : null;
    const current = items.find(item => item.id === currentId);
    if (!vector || !current) return null;
    const [dx, dy] = vector;
    const center = box => [(box.left + box.right) / 2, (box.top + box.bottom) / 2];
    const [cx, cy] = center(current);
    let best = null;
    let bestScore = Infinity;
    let bestAligned = false;
    for (const item of items) {
      if (item.id === currentId || item.disabled || item.hidden) continue;
      const [x, y] = center(item);
      const forward = (x - cx) * dx + (y - cy) * dy;
      if (forward <= 0) continue;
      const sideways = Math.abs((x - cx) * dy - (y - cy) * dx);
      const aligned = dx
        ? item.top < current.bottom && item.bottom > current.top
        : item.left < current.right && item.right > current.left;
      // Prefer a control in the same row or column, then nearby controls.
      const score = forward + 2 * sideways;
      if ((aligned && !bestAligned) || (aligned === bestAligned && score < bestScore)) {
        bestAligned = aligned;
        bestScore = score;
        best = item.id;
      }
    }
    return best;
  }
  return { destination };
});
