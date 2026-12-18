(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.ListDetail = api;
})(globalThis, function () {
  const items = Object.freeze([
    Object.freeze({ id: 'minnow', name: 'Silver Minnow', zone: 'Starter Cove', value: 120, note: 'A small schooling fish found near shore.' }),
    Object.freeze({ id: 'perch', name: 'Harbor Perch', zone: 'Harbor Cove', value: 180, note: 'A striped fish that favors sheltered water.' }),
    Object.freeze({ id: 'ray', name: 'Lantern Ray', zone: 'Deep Reef', value: 920, note: 'A broad, slow-swimming reef fish.' }),
  ]);
  const create = wide => ({ wide: Boolean(wide), selected: null, returnId: null });
  function transition(state, action) {
    if (action.type === 'resize') return { ...state, wide: Boolean(action.wide) };
    if (action.type === 'select' && items.some(item => item.id === action.id)) {
      return { ...state, selected: action.id, returnId: action.id };
    }
    if (action.type === 'back' && state.selected) return { ...state, selected: null };
    return state;
  }
  function view(state) {
    return { listVisible: state.wide || !state.selected, detailVisible: state.wide || Boolean(state.selected),
      backVisible: !state.wide && Boolean(state.selected), item: items.find(item => item.id === state.selected) || null };
  }
  return { items, create, transition, view };
});
