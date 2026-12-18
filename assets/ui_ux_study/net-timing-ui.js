(() => {
  const el = id => document.getElementById(id);
  let phase = 'ready', spec = readSpec(), start = 0, frame = null, pending = null;
  function readSpec() { return NetTiming.windowSpec(Number(el('center').value), el('resist').checked); }
  function draw() {
    for (const [id, half] of [['good', spec.good], ['perfect', spec.perfect]]) {
      const left = Math.max(0, spec.center - half), right = Math.min(1, spec.center + half);
      el(id).style.left = left * 100 + '%';
      el(id).style.width = (right - left) * 100 + '%';
    }
    const seconds = n => (Math.max(0, Math.min(1, n)) * spec.duration).toFixed(3);
    el('details').hidden = !el('guide').checked;
    el('details').textContent = `Perfect ${seconds(spec.center - spec.perfect)}–${seconds(spec.center + spec.perfect)} s · Good region ${seconds(spec.center - spec.good)}–${seconds(spec.center + spec.good)} s. The delay applies after submission.`;
  }
  function controls() {
    const active = phase === 'active', busy = active || phase === 'pending';
    el('start').disabled = busy;
    el('submit').disabled = !active;
    for (const id of ['center', 'resist', 'delay']) el(id).disabled = busy;
  }
  function finish(message) {
    phase = 'ready'; controls(); el('status').textContent = message;
    if (document.activeElement === el('submit')) el('start').focus();
  }
  function tick(now) {
    if (phase !== 'active') return;
    const elapsed = (now - start) / 1000;
    el('cursor').style.left = NetTiming.progress(spec, elapsed) * 100 + '%';
    if (elapsed >= spec.duration) {
      frame = null; finish('Window ended without a submission.'); return;
    }
    frame = requestAnimationFrame(tick);
  }
  function submit() {
    if (phase !== 'active') return;
    const elapsed = Math.max(0, (performance.now() - start) / 1000);
    if (elapsed > spec.duration) { if (frame !== null) cancelAnimationFrame(frame); finish('Window ended without a submission.'); return; }
    if (frame !== null) cancelAnimationFrame(frame);
    frame = null; phase = 'pending'; controls();
    el('cursor').style.left = NetTiming.progress(spec, elapsed) * 100 + '%';
    el('status').textContent = 'Waiting for the simulated server.';
    const delay = Number(el('delay').value);
    pending = setTimeout(() => {
      pending = null;
      const received = elapsed + delay / 1000;
      finish(`Result ${NetTiming.grade(spec, received)} · input at ${elapsed.toFixed(3)} s · received at ${received.toFixed(3)} s.`);
    }, delay);
  }
  el('start').addEventListener('click', () => {
    if (phase !== 'ready') return;
    spec = readSpec(); draw(); phase = 'active'; start = performance.now();
    el('cursor').style.left = '0%';
    el('status').textContent = 'Window active.';
    controls(); el('submit').focus();
    frame = requestAnimationFrame(tick);
  });
  el('submit').addEventListener('click', submit);
  document.addEventListener('keydown', e => {
    if (e.code === 'KeyQ' && !e.repeat && phase === 'active') { e.preventDefault(); submit(); }
  });
  for (const id of ['center', 'resist', 'guide']) el(id).addEventListener('change', () => {
    if (phase === 'ready') { spec = readSpec(); draw(); }
  });
  draw(); controls();
})();
