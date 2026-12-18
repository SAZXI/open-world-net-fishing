(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.QuestDialog = api;
})(globalThis, function () {
  const required = 3;
  function create() { return { phase: 'available', count: 0 }; }
  function transition(state, event) {
    if (event === 'reset') return create();
    if (event === 'accept' && state.phase === 'available') return { ...state, phase: 'collecting' };
    if (event === 'catch' && state.phase === 'collecting') {
      const count = Math.min(required, state.count + 1);
      return { phase: count === required ? 'ready' : 'collecting', count };
    }
    if (event === 'review' && state.phase === 'ready') return { ...state, phase: 'review' };
    if (event === 'back' && state.phase === 'review') return { ...state, phase: 'ready' };
    if (event === 'confirm' && state.phase === 'review') return { phase: 'complete', count: 0 };
    return state;
  }
  function scale(width, height) {
    if (!(width > 0 && height > 0)) throw new Error('Positive viewport required');
    const raw = Math.min(1, width / 1020, height / 600);
    return raw >= .995 ? 1 : Math.max(.55, raw);
  }
  return { create, transition, scale, required };
});
