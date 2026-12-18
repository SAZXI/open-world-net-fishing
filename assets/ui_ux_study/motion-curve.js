(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.MotionCurve = api;
})(globalThis, function () {
  const presets = { linear: null, ease: [.25, .1, .25, 1], 'ease-in': [.42, 0, 1, 1],
    'ease-out': [0, 0, .58, 1], 'ease-in-out': [.42, 0, .58, 1], overshoot: [.3, 1.5, .6, 1] };
  function coordinate(t, a, b) { return 3 * (1 - t) ** 2 * t * a + 3 * (1 - t) * t ** 2 * b + t ** 3; }
  // The study samples input progress in [0,1]. CSS also defines extrapolation.
  function sample(progress, curve) {
    if (!Number.isFinite(progress) || progress < 0 || progress > 1) throw new RangeError('Progress must be in [0,1]');
    if (curve === null) return progress;
    if (!Array.isArray(curve) || curve.length !== 4 || !curve.every(Number.isFinite) ||
        curve[0] < 0 || curve[0] > 1 || curve[2] < 0 || curve[2] > 1) throw new RangeError('Invalid curve');
    if (progress === 0 || progress === 1) return progress;
    const [x1, y1, x2, y2] = curve;
    let low = 0, high = 1;
    for (let i = 0; i < 52; i++) {
      const t = (low + high) / 2;
      if (coordinate(t, x1, x2) < progress) low = t; else high = t;
    }
    return coordinate((low + high) / 2, y1, y2);
  }
  function position(from, to, elapsed, duration, curve, reduced = false) {
    if (![from, to, elapsed, duration].every(Number.isFinite) || duration <= 0 || elapsed < 0) throw new RangeError('Invalid timing');
    return reduced ? to : from + (to - from) * sample(Math.min(1, elapsed / duration), curve);
  }
  return { presets, sample, position };
});
