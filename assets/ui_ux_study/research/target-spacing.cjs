// Rectangular web pointer targets in CSS pixels. Reports spacing geometry only.
function reviewTargets(targets) {
  const ids = new Set();
  for (const t of targets) {
    if (!t || typeof t.id !== "string" || ids.has(t.id) ||
        ![t.x, t.y, t.width, t.height].every(Number.isFinite) ||
        t.width <= 0 || t.height <= 0) {
      throw new RangeError("Targets need unique IDs and finite, positive dimensions.");
    }
    ids.add(t.id);
  }
  const small = t => t.width < 24 || t.height < 24;
  const center = t => ({ x: t.x + t.width / 2, y: t.y + t.height / 2 });
  function distanceToRect(c, t) {
    const dx = Math.max(t.x - c.x, 0, c.x - (t.x + t.width));
    const dy = Math.max(t.y - c.y, 0, c.y - (t.y + t.height));
    return Math.hypot(dx, dy);
  }
  return targets.map(t => {
    if (!small(t)) return { id: t.id, sizeMet: true, spacingConflicts: [] };
    const c = center(t);
    const conflicts = targets.filter(other => {
      if (other === t) return false;
      const o = center(other);
      // Tangency is allowed. Both the actual target and an undersized
      // target's imaginary circle are considered.
      return distanceToRect(c, other) < 12 ||
        (small(other) && Math.hypot(c.x - o.x, c.y - o.y) < 24);
    }).map(other => other.id);
    return { id: t.id, sizeMet: false, spacingConflicts: conflicts };
  });
}
if (require.main === module) {
  for (const gap of [0, 4, 8]) {
    console.log("Gap", gap, reviewTargets([
      { id: "first", x: 0, y: 0, width: 20, height: 20 },
      { id: "second", x: 20 + gap, y: 0, width: 20, height: 20 },
    ]));
  }
}
module.exports = { reviewTargets };
