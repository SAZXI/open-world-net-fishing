(function () {
  const el = id => document.getElementById(id);
  let state = PrivacyModel.create();
  function render() {
    for (const key of PrivacyModel.purposes) el(key).checked = state.draft[key];
    el('privacy-choices').disabled = state.phase !== 'editing';
    el('save-privacy').disabled = state.phase !== 'editing' || !PrivacyModel.changed(state);
    el('deliver-privacy').disabled = state.phase !== 'pending';
    el('check-privacy').disabled = el('retry-privacy').disabled = state.phase !== 'uncertain';
    el('privacy-status').textContent = state.message;
    el('privacy-debug').textContent = `Local collection: ${PrivacyModel.purposes.filter(key => PrivacyModel.enabled(state, key)).join(', ') || 'off'}. Simulated server preferences: ${JSON.stringify(state.server)}.`;
  }
  function act(action) { state = PrivacyModel.transition(state, action); render(); }
  for (const key of PrivacyModel.purposes) el(key).addEventListener('change', () => act({ type: 'edit', key, value: el(key).checked }));
  for (const [id, type] of [['save-privacy', 'save'], ['check-privacy', 'check'], ['retry-privacy', 'retry'], ['reset-privacy', 'reset']]) {
    el(id).addEventListener('click', () => {
      act({ type });
      if (el(id).disabled) el('privacy-status').focus();
    });
  }
  el('deliver-privacy').addEventListener('click', () => {
    act({ type: 'deliver', mode: el('privacy-delivery').value });
    if (el('deliver-privacy').disabled) el('privacy-status').focus();
  });
  render();
})();
