(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.CatchReveal = api;
})(globalThis, function () {
  const samples = [
    { name: 'Perch', rarity: 'Common' },
    { name: 'Bioluminescent Ribbonfish', rarity: 'Legendary' },
    { name: 'Extraordinarily Long Localized Fish Name', rarity: 'Rare' }
  ];
  const modes = ['transient', 'persistent', 'history'];
  function create(mode = 'transient') {
    if (!modes.includes(mode)) throw new RangeError('Unknown mode');
    return { mode, sequence: 0, visible: null, history: [] };
  }
  function catchFish(state, sample) {
    if (!sample || typeof sample.name !== 'string' || typeof sample.rarity !== 'string') throw new TypeError('Invalid sample');
    const entry = { id: state.sequence + 1, name: sample.name, rarity: sample.rarity };
    return { ...state, sequence: entry.id, visible: entry,
      history: state.mode === 'history' ? [entry, ...state.history].slice(0, 10) : [] };
  }
  function expire(state, id) {
    return state.mode === 'transient' && state.visible?.id === id ? { ...state, visible: null } : state;
  }
  function dismiss(state) { return { ...state, visible: null }; }
  return { samples, modes, create, catchFish, expire, dismiss };
});
