(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.HudUpdateRate = api;
})(globalThis, function () {
  // Ideal, evenly spaced render ticks. Updates occur on the first render tick
  // in each requested interval, using the current time rather than a queued value.
  function simulate({ renderHz = 60, updateHz = 15, duration = 1.4, width = 240 } = {}) {
    if (![renderHz, updateHz, duration, width].every(n => Number.isFinite(n) && n > 0) ||
        renderHz > 240 || updateHz > renderHz || duration > 10) throw new RangeError('Invalid sampling settings');
    const frames = [];
    let lastBucket = -1, lastTime = 0, updates = 0, maxLag = 0;
    const count = Math.ceil(duration * renderHz - 1e-9);
    for (let i = 0; i <= count; i++) {
      const time = Math.min(duration, i / renderHz);
      const bucket = Math.floor(time * updateHz + 1e-9);
      if (bucket !== lastBucket || i === count) {
        lastBucket = bucket;
        lastTime = time;
        updates++;
      }
      const lag = Math.max(0, time - lastTime);
      maxLag = Math.max(maxLag, lag);
      frames.push({ time, shownTime: lastTime, lag, actual: time / duration,
        shown: lastTime / duration, distance: lag / duration * width });
    }
    return { frames, updates, maxLag, maxDistance: maxLag / duration * width };
  }
  function atTime(result, time) {
    if (!Number.isFinite(time)) throw new RangeError('Invalid time');
    const frames = result.frames;
    let selected = frames[0];
    for (const frame of frames) {
      if (frame.time > time + 1e-9) break;
      selected = frame;
    }
    return selected;
  }
  return { simulate, atTime };
});
