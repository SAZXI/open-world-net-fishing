(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.MarketDockLayout = api;
})(globalThis, function () {
  "use strict";
  const screens = {
    sell: { w: 436, h: 396, tabs: [54, 56, 76], tabX: 148, closeX: 394 },
    nets: { w: 436, h: 348, tabs: [54, 56, 76], tabX: 148, closeX: 394 },
    upgrades: { w: 436, h: 348, tabs: [54, 56, 76], tabX: 148, closeX: 394 },
    boats: { w: 432, h: 316, tabs: [64, 76], tabX: 201, closeX: 390 }
  };
  function layout(id, width, height, top = 0, bottom = 0) {
    const s = Object.hasOwn(screens, id) ? screens[id] : null;
    if (!s || ![width, height].every(n => Number.isFinite(n) && n > 0) ||
      ![top, bottom].every(n => Number.isFinite(n) && n >= 0) || top + bottom >= height)
      throw new RangeError("Invalid screen or viewport");
    const scale = Math.min(width / 1020, height / 600);
    const k = scale >= .995 ? 1 : Math.max(.55, scale);
    const safe = { x: 0, y: top, w: width, h: height - top - bottom };
    const center = (w, h) => ({ x: (width - w) / 2, y: top + (safe.h - h) / 2, w, h });
    const current = center(s.w * k, s.h * k);
    const rect = (x, y, w, h) => ({ x: current.x + x * k, y: current.y + y * k, w: w * k, h: h * k });
    const currentControls = [rect(s.closeX, 12, 28, 28)];
    let x = s.tabX;
    for (const w of s.tabs) { currentControls.push(rect(x, 12, w, 28)); x += w + 6; }
    // This proposal keeps rendered targets at least 44 units and scrolls the content.
    const w = Math.min(480, width - 24), h = Math.min(440, safe.h - 24);
    const tabCount = s.tabs.length;
    const stacked = w < 320;
    const header = 52, tabHeight = stacked ? 48 * tabCount : 48;
    const footer = id === "sell" ? (stacked ? 104 : 52) : id === "boats" ? 52 : 0;
    const bodyHeight = h - header - tabHeight - footer - 16;
    let proposed = null;
    if (w >= 68 && bodyHeight >= 48 && (stacked || w >= 44 * tabCount + 8 * (tabCount + 1))) {
      const panel = center(w, h);
      const close = { x: panel.x + w - 52, y: panel.y + 4, w: 44, h: 44 };
      const tabWidth = (w - 16 - 6 * (tabCount - 1)) / tabCount;
      const tabs = s.tabs.map((_, i) => ({
        x: panel.x + 8 + (stacked ? 0 : i * (tabWidth + 6)),
        y: panel.y + header + (stacked ? i * 48 : 0),
        w: stacked ? w - 16 : tabWidth, h: 44
      }));
      const body = { x: panel.x + 8, y: panel.y + header + tabHeight, w: w - 16, h: bodyHeight };
      proposed = { panel, close, tabs, body, footerHeight: footer };
    }
    return { scale: k, safe, current, currentControls, proposed };
  }
  return { screens, layout };
});
