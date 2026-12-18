(function () {
  let state = Collaboration.create();
  let lastLog = null;
  const panels = [...document.querySelectorAll('[data-actor]')];
  const el = id => document.getElementById(id);
  function render() {
    const { destination, time } = state.server.values;
    const shared = `${destination} · ${time}`;
    if (el('shared-values').textContent !== shared) el('shared-values').textContent = shared;
    if (lastLog !== state.log) {
      el('activity-log').replaceChildren(...state.log.map(message => {
        const item = document.createElement('li'); item.textContent = message; return item;
      }));
      lastLog = state.log;
    }
    for (const panel of panels) {
      const editor = state.editors[panel.dataset.actor];
      for (const input of panel.querySelectorAll('[data-field]')) {
        const value = editor.draft[input.dataset.field];
        if (input.value !== value) input.value = value;
      }
      panel.querySelector('[data-action="rebase"]').hidden = !editor.conflict.length;
      panel.querySelector('[data-action="undo"]').disabled = !editor.undo;
      panel.querySelector('.editor-status').textContent = editor.error || '';
    }
  }
  function act(action) { state = Collaboration.transition(state, action); render(); }
  for (const panel of panels) {
    const actor = panel.dataset.actor;
    for (const input of panel.querySelectorAll('[data-field]')) {
      input.addEventListener('input', () => act({ type: 'edit', actor, field: input.dataset.field, value: input.value }));
    }
    for (const button of panel.querySelectorAll('[data-action]')) {
      button.addEventListener('click', () => {
        act({ type: button.dataset.action, actor });
        if (button.hidden || button.disabled) panel.querySelector('[data-action="save"]').focus();
      });
    }
  }
  el('reset-collaboration').addEventListener('click', () => act({ type: 'reset' }));
  render();
})();
