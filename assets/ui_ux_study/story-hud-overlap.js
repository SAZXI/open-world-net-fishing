(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.StoryHudOverlap = api;
})(globalThis, function () {
  "use strict";
  const phases = ["idle", "soaking", "challenge"];
  function intersection(a, b) {
    const w = Math.max(0, Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x));
    const h = Math.max(0, Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y));
    return { w, h, area: w * h };
  }
  function layout(width, height, topInset, story, phase, context = "play") {
    if (![width, height].every(n => Number.isFinite(n) && n > 0) ||
      !Number.isFinite(topInset) || topInset < 0 || topInset >= height ||
      !["banner", "dialogue"].includes(story) || !phases.includes(phase) ||
      !["play", "market", "marketGear", "dock"].includes(context)) throw new RangeError("Invalid layout");
    const raw = Math.min(width / 1020, height / 600);
    const k = raw >= .995 ? 1 : Math.max(.55, raw);
    const widths = phase === "idle" ? [186, 80, 108] : [186, 80, 108, 78];
    const total = (widths.reduce((a, b) => a + b, 0) + 8 * (widths.length - 1)) * k;
    let x = (width - total) / 2;
    const hud = widths.map(w => {
      const r = { x, y: height - 58 * k, w: w * k, h: 38 * k };
      x += (w + 8) * k;
      return r;
    });
    if (phase === "challenge") {
      hud.push({ x: (width - 240 * k) / 2, y: height - 82 * k, w: 240 * k, h: 18 * k });
      hud.push({ x: (width - 140 * k) / 2, y: height - 100 * k, w: 140 * k, h: 16 * k });
    }
    const sw = (story === "banner" ? 370 : 440) * k;
    const sh = (story === "banner" ? 58 : 176) * k;
    const bottomOffset = (story === "banner" ? 112 : 28) * k;
    const current = { x: (width - sw) / 2, y: height - bottomOffset - sh, w: sw, h: sh };
    const collisions = hud.map(r => intersection(current, r));
    let foreground = null;
    if (context !== "play") {
      const w = (context === "dock" ? 432 : 436) * k;
      const h = (context === "dock" ? 316 : context === "marketGear" ? 348 : 396) * k;
      foreground = { x: (width - w) / 2, y: topInset + (height - topInset - h) / 2, w, h };
    }
    const covered = foreground ? intersection(current, foreground) : { w: 0, h: 0, area: 0 };
    const detail = (name, x, y, w, h) => {
      const rect = { x: current.x + x * k, y: current.y + y * k, w: w * k, h: h * k };
      const hit = foreground ? intersection(rect, foreground) : { w: 0, h: 0, area: 0 };
      return { name, rect, coveredFraction: hit.area / (rect.w * rect.h) };
    };
    const details = story === "banner"
      ? [detail("Watch", 220, 14, 72, 30), detail("Later", 300, 14, 60, 30)]
      : [detail("Dialogue text", 16, 62, 408, 72), detail("Skip", 374, 9, 54, 22),
        detail("Next", 338, 138, 88, 28)];
    const lower = Math.min(...hud.map(r => r.y)) - 12;
    const upper = topInset + 12;
    const available = lower - upper;
    const pw = Math.min(story === "banner" ? 440 : 560, width - 24);
    const desired = story === "banner" ? 68 : 240;
    const minimum = story === "banner" ? 68 : 180;
    const ph = Math.min(desired, available);
    const proposed = context === "play" && pw >= 250 && ph >= minimum
      ? { x: (width - pw) / 2, y: lower - ph, w: pw, h: ph } : null;
    return { scale: k, hud, current, collisions, foreground, covered, details, proposed,
      deferred: !proposed, reason: context !== "play" ? "open menu" : !proposed ? "insufficient space" : null };
  }
  function create(policy) {
    if (!["source", "exclusive"].includes(policy)) throw new RangeError("Invalid policy");
    return { policy, menu: null, story: "none", line: 0, log: [] };
  }
  function transition(s, action) {
    const next = { ...s, log: [...s.log] };
    const note = text => next.log.push(text);
    switch (action) {
      case "unlock":
        if (s.story !== "none") return s;
        next.story = "banner"; note("Episode unlocked"); break;
      case "dock":
      case "market":
        next.menu = action; note("Open " + action); break;
      case "close":
        if (!s.menu) return s;
        next.menu = null; note("Close menu"); break;
      case "watch":
        if (s.story !== "banner" || s.menu) return s;
        next.story = "dialogue"; next.line = 1; note("Read line 1"); break;
      case "next":
        if (s.story !== "dialogue" || (s.policy === "exclusive" && s.menu)) return s;
        if (s.line === 4) { next.story = "complete"; note("Finish episode"); }
        else { next.line++; note("Advance to line " + next.line + (s.menu ? " while menu is open" : "")); }
        break;
      default: return s;
    }
    return next;
  }
  function presentation(s) {
    const deferred = s.policy === "exclusive" && Boolean(s.menu) && ["banner", "dialogue"].includes(s.story);
    return { story: deferred ? "deferred" : s.story, line: s.line, menu: s.menu };
  }
  return { phases, intersection, layout, create, transition, presentation };
});
