(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.SearchCombo = api;
})(globalThis, function () {
  const create = () => ({ query: '', token: 0, phase: 'closed', items: [], active: -1 });
  function transition(state, action) {
    switch (action.type) {
      case 'query':
      case 'open': {
        const query = action.type === 'query' ? action.value : state.query;
        return { query, token: state.token + 1, phase: query.trim() ? 'loading' : 'closed', items: [], active: -1 };
      }
      case 'result':
        if (state.phase !== 'loading' || action.token !== state.token) return state;
        return { ...state, phase: action.items.length ? 'ready' : 'empty', items: [...action.items], active: -1 };
      case 'error':
        return state.phase === 'loading' && action.token === state.token ? { ...state, phase: 'error' } : state;
      case 'move':
        if (state.phase !== 'ready' || ![1, -1].includes(action.direction)) return state;
        return { ...state, active: state.active < 0 ? (action.direction === 1 ? 0 : state.items.length - 1)
          : Math.max(0, Math.min(state.items.length - 1, state.active + action.direction)) };
      case 'choose': {
        const item = state.phase === 'ready' ? state.items.find(item => item.id === action.id) : null;
        return item ? { query: item.name, token: state.token + 1, phase: 'closed', items: [], active: -1 } : state;
      }
      case 'dismiss': return { ...state, token: state.token + 1, phase: 'closed', items: [], active: -1 };
      default: return state;
    }
  }
  return { create, transition };
});
