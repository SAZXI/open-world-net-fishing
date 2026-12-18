(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.PrivacyModel = api;
})(globalThis, function () {
  const purposes = ['analytics', 'diagnostics'];
  const create = () => ({ confirmed: { analytics: false, diagnostics: false },
    draft: { analytics: false, diagnostics: false }, server: { analytics: false, diagnostics: false },
    receipts: {}, sequence: 0, phase: 'editing', request: null, message: '' });
  const changed = state => purposes.some(key => state.draft[key] !== state.confirmed[key]);
  const enabled = (state, key) => purposes.includes(key) && state.phase === 'editing'
    && state.confirmed[key] && state.draft[key];
  function transition(state, action) {
    if (action.type === 'reset') return create();
    if (action.type === 'edit' && state.phase === 'editing' && purposes.includes(action.key) && typeof action.value === 'boolean') {
      return { ...state, draft: { ...state.draft, [action.key]: action.value }, message: '' };
    }
    if (action.type === 'save' && state.phase === 'editing' && changed(state)) {
      const sequence = state.sequence + 1;
      return { ...state, sequence, phase: 'pending', request: { id: sequence, values: { ...state.draft } }, message: 'Saving preferences…' };
    }
    if (action.type === 'deliver' && state.phase === 'pending' && ['success', 'lost_request', 'lost_response'].includes(action.mode)) {
      if (action.mode === 'lost_request') return { ...state, phase: 'uncertain', message: 'Save outcome unknown. Check status or retry.' };
      const server = { ...state.request.values };
      const receipts = { ...state.receipts, [state.request.id]: server };
      if (action.mode === 'lost_response') return { ...state, server, receipts, phase: 'uncertain', message: 'Save outcome unknown. Check status or retry.' };
      return { ...state, server, receipts, confirmed: server, phase: 'editing', request: null, message: 'Preferences saved.' };
    }
    if (action.type === 'retry' && state.phase === 'uncertain') return { ...state, phase: 'pending', message: 'Retrying the same save…' };
    if (action.type === 'check' && state.phase === 'uncertain') {
      const receipt = state.receipts[state.request.id];
      return receipt ? { ...state, confirmed: receipt, phase: 'editing', request: null, message: 'Preferences saved.' }
        : { ...state, phase: 'editing', request: null, message: 'Save was not received. Review and save again.' };
    }
    return state;
  }
  return { purposes, create, changed, enabled, transition };
});
