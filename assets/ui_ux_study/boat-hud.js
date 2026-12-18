(function () {
  const el = id => document.getElementById(id);
  let state = BoatMode.create();
  function render() {
    const automatic = state.mode === 'automatic';
    const ashore = state.mode === 'ashore';
    el('mode-title').textContent = automatic ? 'Auto-sailing' : ashore ? 'Not at the helm' : 'Manual helm';
    el('mode-detail').textContent = automatic
      ? `${state.destination} · 240 m direct distance. Steer to take over.`
      : ashore ? 'Board to return to manual control.' : 'Choose a destination to set a course.';
    el('course-controls').hidden = automatic || ashore;
    el('cancel-course').hidden = !automatic;
    el('simulate-steer').disabled = !automatic;
    el('simulate-arrive').disabled = !automatic;
    el('simulate-exit').disabled = ashore;
    el('simulate-board').disabled = !ashore;
    el('hud-status').textContent = state.lastEvent;
  }
  function act(action) {
    state = BoatMode.transition(state, action);
    render();
  }
  el('set-course').addEventListener('click', () => {
    act({ type: 'course', destination: el('hud-destination').value });
    if (state.mode === 'automatic') el('cancel-course').focus();
  });
  el('cancel-course').addEventListener('click', () => {
    act({ type: 'cancel' });
    el('hud-destination').focus();
  });
  for (const [id, type] of [['simulate-steer', 'steer'], ['simulate-arrive', 'arrive'],
    ['simulate-exit', 'exit'], ['simulate-board', 'board'], ['simulate-reset', 'reset']]) {
    el(id).addEventListener('click', () => {
      act({ type });
      if (el(id).disabled) el('simulate-reset').focus();
    });
  }
  render();
})();
