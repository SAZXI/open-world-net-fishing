(() => {
  const el = id => document.getElementById(id);
  const media = matchMedia('(prefers-reduced-motion: reduce)');
  const heights = { 666: 374, 750: 381, 1280: 720 };
  let state = CatchReveal.create(), timer = null, generation = 0;
  function clearTimer() {
    generation++;
    if (timer !== null) clearTimeout(timer);
    timer = null;
  }
  function preference() {
    const reduced = media.matches || el('reduce').checked;
    el('scene').dataset.reduce = String(reduced);
    el('preference').textContent = media.matches ? 'System reduced motion is on.' : 'System reduced motion is off.';
  }
  function render() {
    const entry = state.visible;
    el('result').hidden = !entry;
    el('result-name').textContent = entry?.name || '';
    el('result-rarity').textContent = entry?.rarity || '';
    el('dismiss').hidden = state.mode === 'transient';
    el('history').hidden = state.mode !== 'history';
    el('history-empty').hidden = state.history.length > 0;
    el('history-list').replaceChildren(...state.history.map(item => {
      const li = document.createElement('li');
      li.textContent = item.name + ' · ' + item.rarity;
      return li;
    }));
    const width = el('width').value, height = heights[width];
    el('scene').style.setProperty('--preview-width', width + 'px');
    el('scene').style.setProperty('--preview-height', height + 'px');
    const rect = el('scene').getBoundingClientRect();
    el('measure').textContent = `Requested preview ${width} × ${height} · displayed ${Math.round(rect.width)} × ${Math.round(rect.height)} CSS px`;
    preference();
  }
  el('catch').addEventListener('click', () => {
    clearTimer();
    state = CatchReveal.catchFish(state, CatchReveal.samples[Number(el('sample').value)]);
    el('result').dataset.enter = 'false';
    render();
    // Restart the decorative animation for a replacement result.
    void el('result').offsetWidth;
    el('result').dataset.enter = 'true';
    el('status').textContent = `Sample catch ${state.visible.id}. ${state.visible.name}, ${state.visible.rarity}.`;
    if (state.mode === 'transient') {
      const id = state.visible.id;
      const active = generation;
      timer = setTimeout(() => {
        if (active !== generation) return;
        state = CatchReveal.expire(state, id);
        timer = null;
        render();
      }, 1750);
    }
  });
  el('dismiss').addEventListener('click', () => {
    clearTimer(); state = CatchReveal.dismiss(state); render();
    el('status').textContent = 'Result dismissed.';
    el('catch').focus();
  });
  function reset() {
    clearTimer(); state = CatchReveal.create(el('mode').value);
    el('result').dataset.enter = 'false';
    el('status').textContent = 'Study reset.';
    render();
  }
  el('mode').addEventListener('change', reset);
  el('reset').addEventListener('click', reset);
  el('width').addEventListener('change', render);
  el('reduce').addEventListener('change', preference);
  media.addEventListener('change', preference);
  new ResizeObserver(render).observe(el('scene'));
  render();
})();
