(() => {
  const element = id => document.getElementById(id);
  const curve = element('curve'), duration = element('duration'), reduce = element('reduce');
  const marker = element('marker'), toggle = element('toggle'), status = element('status');
  const scrub = element('scrub'), media = matchMedia('(prefers-reduced-motion: reduce)');
  let current = 0, target = 0, frame = null;
  const selectedCurve = () => MotionCurve.presets[curve.value];
  const reduced = () => media.matches || reduce.checked;
  function place(value) {
    current = value;
    marker.style.left = `${value * 100}%`;
  }
  function cancel() {
    if (frame !== null) cancelAnimationFrame(frame);
    frame = null;
  }
  function showProgress() {
    const progress = Number(scrub.value) / 100;
    const value = MotionCurve.sample(progress, selectedCurve());
    element('point').setAttribute('cx', 20 + 260 * progress);
    element('point').setAttribute('cy', 130 - 80 * value);
    element('readout').textContent = `${Math.round(progress * 100)}% time · ${(value * 100).toFixed(1)}% distance`;
  }
  function drawCurve() {
    const points = Array.from({ length: 101 }, (_, i) => {
      const p = i / 100;
      return `${i === 0 ? 'M' : 'L'}${20 + 260 * p} ${130 - 80 * MotionCurve.sample(p, selectedCurve())}`;
    });
    element('curve-path').setAttribute('d', points.join(' '));
    showProgress();
  }
  function updatePreference() {
    element('preference').textContent = media.matches ? 'System reduced motion is on.' : 'System reduced motion is off.';
    if (reduced()) { cancel(); place(target); }
  }
  toggle.addEventListener('click', () => {
    cancel();
    target = target === 0 ? 1 : 0;
    toggle.setAttribute('aria-pressed', String(target === 1));
    status.textContent = target === 1 ? 'Panel open.' : 'Panel closed.';
    if (reduced()) { place(target); return; }
    const from = current, to = target, ms = Number(duration.value), timing = selectedCurve();
    const start = performance.now();
    function tick(now) {
      const elapsed = Math.max(0, now - start);
      place(MotionCurve.position(from, to, elapsed, ms, timing));
      if (elapsed < ms) frame = requestAnimationFrame(tick);
      else { frame = null; place(to); }
    }
    frame = requestAnimationFrame(tick);
  });
  // Apply changed settings to the next transition and settle the current one.
  function settle() { cancel(); place(target); }
  curve.addEventListener('change', () => { settle(); drawCurve(); });
  duration.addEventListener('change', settle);
  reduce.addEventListener('change', updatePreference);
  media.addEventListener('change', updatePreference);
  scrub.addEventListener('input', showProgress);
  drawCurve();
  updatePreference();
  status.textContent = 'Panel closed.';
})();
