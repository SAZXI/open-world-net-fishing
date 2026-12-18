(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.Collaboration = api;
})(globalThis, function () {
  const fields = ['destination', 'time'];
  const actors = ['Ari', 'Bo'];
  const snapshot = server => ({ values: { ...server.values }, versions: { ...server.versions } });
  function create() {
    const server = { values: { destination: 'Deep Reef', time: '09:00' }, versions: { destination: 0, time: 0 } };
    return { server, editors: Object.fromEntries(actors.map(a => [a, { base: snapshot(server), draft: { ...server.values }, undo: null, conflict: [] }])), log: [] };
  }
  function transition(state, action) {
    if (action.type === 'reset') return create();
    if (!actors.includes(action.actor)) return state;
    const actor = action.actor, editor = state.editors[actor];
    const update = next => ({ ...state, editors: { ...state.editors, [actor]: next } });
    if (action.type === 'edit' && fields.includes(action.field) && typeof action.value === 'string') {
      return update({ ...editor, draft: { ...editor.draft, [action.field]: action.value }, conflict: [], error: '' });
    }
    if (action.type === 'reload') return update({ ...editor, base: snapshot(state.server), draft: { ...state.server.values }, conflict: [], error: 'Draft reloaded.' });
    if (action.type === 'rebase') {
      if (!editor.conflict.length) return state;
      const draft = { ...state.server.values };
      for (const key of fields) if (editor.draft[key] !== editor.base.values[key]) draft[key] = editor.draft[key];
      return update({ ...editor, base: snapshot(state.server), draft, conflict: [], error: 'Draft updated. Review before saving.' });
    }
    if (action.type === 'save') {
      if (fields.some(key => !editor.draft[key].trim() || editor.draft[key].length > 40)) return update({ ...editor, error: 'Enter both values, up to 40 characters each.' });
      const changed = fields.filter(key => editor.draft[key] !== editor.base.values[key] && editor.draft[key] !== state.server.values[key]);
      const conflict = changed.filter(key => editor.base.versions[key] !== state.server.versions[key]);
      if (conflict.length) return update({ ...editor, conflict, error: `Another editor changed ${conflict.join(', ')}. Review the current values.` });
      const values = { ...state.server.values }, versions = { ...state.server.versions };
      const undo = {};
      for (const key of changed) {
        const before = values[key];
        values[key] = editor.draft[key];
        versions[key]++;
        undo[key] = { before, version: versions[key] };
      }
      const server = { values, versions };
      return { ...state, server, editors: { ...state.editors, [actor]: { base: snapshot(server), draft: { ...values }, undo: changed.length ? undo : editor.undo, conflict: [], error: changed.length ? 'Changes saved.' : 'Draft matches the shared plan.' } },
        log: changed.length ? [...state.log, `${actor} changed ${changed.join(', ')}.`] : state.log };
    }
    if (action.type === 'undo' && editor.undo) {
      if (fields.some(key => editor.draft[key] !== editor.base.values[key])) {
        return update({ ...editor, error: 'Save or discard your draft before undoing.' });
      }
      const keys = Object.keys(editor.undo);
      if (keys.some(key => state.server.versions[key] !== editor.undo[key].version)) {
        return update({ ...editor, error: 'Cannot undo because another change affected these fields.' });
      }
      const values = { ...state.server.values }, versions = { ...state.server.versions };
      for (const key of keys) { values[key] = editor.undo[key].before; versions[key]++; }
      const server = { values, versions };
      return { ...state, server, editors: { ...state.editors, [actor]: { base: snapshot(server), draft: { ...values }, undo: null, conflict: [], error: 'Your change was undone.' } },
        log: [...state.log, `${actor} undid their last change.`] };
    }
    return state;
  }
  return { fields, actors, create, transition };
});
