(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.NetTiming = api;
})(globalThis, function () {
  // Source-based model of the default Challenge window. Event modifiers can change widths.
  function windowSpec(center = .63, resisting = false, eventScale = 1) {
    if (!Number.isFinite(center) || center < .48 || center > .78 ||
        !Number.isFinite(eventScale) || eventScale <= 0) throw new RangeError('Invalid window');
    const scale = (resisting ? .8 : 1) * eventScale;
    return { duration: 1.4, center, perfect: Math.min(.14, .08 * scale),
      good: Math.min(.30, .19 * scale), grace: .12 };
  }
  function grade(window, serverElapsed) {
    if (!Number.isFinite(serverElapsed)) throw new RangeError('Invalid time');
    if (serverElapsed < 0 || serverElapsed > window.duration + window.grace) return 'Miss';
    const progress = Math.min(1, serverElapsed / Math.max(window.duration, .1));
    const delta = Math.abs(progress - window.center);
    if (delta <= window.perfect) return 'Perfect';
    if (delta <= window.good) return 'Good';
    return 'Miss';
  }
  function progress(window, elapsed) {
    if (!Number.isFinite(elapsed)) throw new RangeError('Invalid time');
    return Math.max(0, Math.min(1, elapsed / window.duration));
  }
  return { windowSpec, grade, progress };
});
