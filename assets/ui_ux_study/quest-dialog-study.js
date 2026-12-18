(function () {
  const el = id => document.getElementById(id);
  const sizes = { desktop: [1280, 720], modern: [750, 381], compact: [666, 374] };
  let state = QuestDialog.create(), open = true;
  function render() {
    const phase = state.phase;
    el('dialog').hidden = !open;
    el('open').hidden = open;
    el('heading').textContent = phase === 'review' ? 'Review turn-in' : phase === 'complete' ? 'Quest completed' : 'First Haul on the Cove';
    el('dialogue').textContent = phase === 'complete' ? 'Thanks for bringing the Perch.' : el('long-copy').checked
      ? 'Easy hands, steady knot. Bring me three Perch from the cove beside Sunny Island. Check your bag before returning, especially if you want to keep a valuable catch.'
      : 'Bring me 3 Perch from the cove.';
    el('count').textContent = phase === 'complete' ? 'Delivery complete' : `Perch in bag: ${state.count} / 3`;
    el('bar').value = phase === 'complete' ? 3 : state.count;
    el('consequence').hidden = phase !== 'review';
    el('back').hidden = phase !== 'review';
    const actions = { available: 'Accept quest', collecting: `Need ${3 - state.count} more Perch`, ready: 'Review turn-in', review: 'Turn in 3 fish', complete: 'Quest complete' };
    el('action').textContent = actions[phase];
    el('action').setAttribute('aria-disabled', String(phase === 'collecting' || phase === 'complete'));
    el('catch').disabled = phase !== 'collecting';
    el('scene').dataset.layout = el('layout').value;
    el('scene').dataset.text = el('text-size').value;
    const [width, height] = sizes[el('viewport').value];
    el('scene').style.setProperty('--scene-width', `${width}px`);
    measure(height);
  }
  function measure(height) {
    const scene = el('scene');
    const width = Math.min(sizes[el('viewport').value][0], scene.clientWidth);
    if (!width) return;
    const scale = QuestDialog.scale(width, height);
    scene.style.setProperty('--scale', scale);
    const close = el('close').getBoundingClientRect();
    const control = open ? `close control ${close.width.toFixed(1)} × ${close.height.toFixed(1)} CSS px` : 'dialog closed';
    el('measure').textContent = `Study width ${width}px · proportional scale ${scale.toFixed(3)} · ${control}`;
  }
  function update(event, message) {
    state = QuestDialog.transition(state, event);
    el('status').textContent = message;
    render();
  }
  el('action').addEventListener('click', () => {
    if (state.phase === 'available') update('accept', 'Quest accepted. Collect three Perch.');
    else if (state.phase === 'ready') { update('review', 'Review the fish before turning in.'); el('heading').focus(); }
    else if (state.phase === 'review') { update('confirm', 'Delivered three Perch. Reward received.'); el('heading').focus(); }
  });
  el('back').addEventListener('click', () => { update('back', 'Turn-in canceled. Fish remain in your bag.'); el('action').focus(); });
  function close() { open = false; render(); el('open').focus(); }
  el('close').addEventListener('click', close);
  el('dialog').addEventListener('keydown', e => { if (e.key === 'Escape') { e.preventDefault(); close(); } });
  el('open').addEventListener('click', () => { open = true; render(); el('heading').focus(); });
  el('catch').addEventListener('click', () => {
    update('catch', 'Perch added to the bag.');
    if (state.phase === 'ready') { el('status').textContent = 'Three Perch collected. Return to Barnaby.'; el('action').focus(); }
  });
  el('reset').addEventListener('click', () => { open = true; update('reset', 'Quest reset.'); });
  for (const id of ['layout', 'viewport', 'text-size', 'long-copy']) el(id).addEventListener('change', render);
  new ResizeObserver(() => measure(sizes[el('viewport').value][1])).observe(el('scene'));
  render();
})();
