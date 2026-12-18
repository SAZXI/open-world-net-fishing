const kinds = ['info', 'action', 'urgent'];
function create() { return { now: 0, modal: false, active: null, queue: [], history: [] }; }
function schedule(state) {
  if (state.active || state.modal || !state.queue.length) return state;
  const [id, ...queue] = state.queue;
  const event = state.history.find(item => item.id === id);
  return { ...state, queue, active: { id, expires: event.kind === 'urgent' ? null : state.now + (event.kind === 'action' ? 5000 : 3000) } };
}
function transition(state, action) {
  if (action.type === 'event') {
    const { id, kind, message } = action;
    if (typeof id !== 'string' || !id || !kinds.includes(kind) || typeof message !== 'string' || !message.trim()) throw new RangeError('Invalid notification');
    if (state.history.some(item => item.id === id)) return state;
    const item = { id, kind, message, resolved: false };
    const next = { ...state, history: [...state.history, item] };
    if (state.modal && kind === 'urgent') return { ...next, queue: [id, ...state.queue] }; // Also available inline.
    if (kind === 'urgent') {
      const activeEvent = state.history.find(entry => entry.id === state.active?.id);
      if (activeEvent && activeEvent.kind !== 'urgent') return { ...next, active: { id, expires: null } };
      return schedule({ ...next, queue: [id, ...state.queue] });
    }
    return schedule({ ...next, queue: [...state.queue, id] });
  }
  if (action.type === 'tick') {
    if (!Number.isFinite(action.now) || action.now < state.now) throw new RangeError('Time must be monotonic');
    let next = { ...state, now: action.now };
    if (next.active?.expires !== null && next.active?.expires <= next.now) next = { ...next, active: null };
    return schedule(next);
  }
  if (action.type === 'modal') {
    if (typeof action.open !== 'boolean') throw new RangeError('Modal state must be boolean');
    const current = state.history.find(item => item.id === state.active?.id);
    const queue = action.open && current?.kind === 'urgent' ? [current.id, ...state.queue] : state.queue;
    return schedule({ ...state, queue, modal: action.open, active: action.open ? null : state.active });
  }
  if (action.type === 'dismiss') return schedule({ ...state, active: null });
  if (action.type === 'resolve') {
    const history = state.history.map(item => item.id === action.id ? { ...item, resolved: true } : item);
    return schedule({ ...state, history, active: state.active?.id === action.id ? null : state.active,
      queue: state.queue.filter(id => id !== action.id) });
  }
  return state;
}
function visible(state) {
  return { banner: state.active ? state.history.find(item => item.id === state.active.id) : null,
    inlineUrgent: state.modal ? state.history.filter(item => item.kind === 'urgent' && !item.resolved) : [],
    history: state.history };
}
module.exports = { create, transition, visible };
if (require.main === module) {
  let state = create();
  const actions = [
    { type: 'event', id: 'sale', kind: 'info', message: 'Fish sold.' },
    { type: 'modal', open: true },
    { type: 'event', id: 'bag', kind: 'action', message: 'Bag is full.' },
    { type: 'event', id: 'save', kind: 'urgent', message: 'Sale outcome needs checking.' },
    { type: 'modal', open: false }, { type: 'tick', now: 6000 },
  ];
  for (const action of actions) { state = transition(state, action); console.log(action.type, visible(state)); }
}
