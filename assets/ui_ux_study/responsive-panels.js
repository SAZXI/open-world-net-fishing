(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.ResponsivePanels = api;
})(globalThis, function () {
  "use strict";
  // Source size limits and close-button heights. Engine layout is not reproduced.
  const panels = {
    fishBook: { name: "Fish Book", width: 720, height: 600, close: 44 },
    daily: { name: "Daily Tasks", width: 444, height: 430, close: 44 },
    quest: { name: "NPC Quest", width: 380, height: 324, close: 44 },
  };
  function scaleFor(width, height) {
    if (![width, height].every(n => Number.isFinite(n) && n > 0)) throw new RangeError("Invalid viewport");
    const raw = Math.min(1, width / 1020, height / 600);
    return raw >= .995 ? 1 : Math.max(.55, raw);
  }
  function layout(id, width, height, insets = { top: 0, bottom: 0, left: 0, right: 0 }) {
    const panel = Object.hasOwn(panels, id) ? panels[id] : null;
    const edges = [insets.top, insets.bottom, insets.left, insets.right];
    if (!panel || !edges.every(n => Number.isFinite(n) && n >= 0)) throw new RangeError("Invalid panel or insets");
    const scale = scaleFor(width, height);
    const safe = { x: insets.left, y: insets.top, w: width - insets.left - insets.right,
      h: height - insets.top - insets.bottom };
    if (safe.w <= 0 || safe.h <= 0) throw new RangeError("Insets consume viewport");
    function center(w, h) {
      return { x: safe.x + (safe.w - w) / 2, y: safe.y + (safe.h - h) / 2, w, h };
    }
    const widthOffset = id === "fishBook" ? Math.max(240, Math.min(panel.width, safe.w - 24)) :
      id === "daily" ? Math.min(panel.width, safe.w - 24) : panel.width;
    const heightOffset = id === "fishBook" ? Math.max(220, Math.min(panel.height, safe.h - (safe.h < 460 ? 20 : 72))) :
      id === "daily" ? Math.min(panel.height, safe.h - 12) : panel.height;
    const current = center(widthOffset * scale, heightOffset * scale);
    const overflow = { x: Math.max(0, (current.w - safe.w) / 2), y: Math.max(0, (current.h - safe.h) / 2) };
    // Proposed layout preserves a 44-unit close target and scrolls the body if needed.
    const w = Math.min(panel.width, Math.max(0, safe.w - 24));
    const h = Math.min(panel.height, Math.max(0, safe.h - 24));
    const supported = w >= 68 && h >= 68;
    const proposed = supported ? center(w, h) : null;
    return { scale, safe, current, close: panel.close * scale, overflow, proposed,
      scrollBody: supported && h < panel.height, proposedClose: supported ? 44 : null };
  }
  return { panels, scaleFor, layout };
});
