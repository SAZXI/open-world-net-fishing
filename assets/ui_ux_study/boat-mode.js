(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.BoatMode = api;
})(globalThis, function () {
  const destinations = Object.freeze(['Sunny Island', 'Lantern Harbor', 'Deep Reef']);
  const create = () => ({ mode: 'manual', destination: null, lastEvent: '' });
  function transition(state, action) {
    if (action.type === 'reset') return create();
    if (action.type === 'exit' && state.mode !== 'ashore') {
      return { mode: 'ashore', destination: null, lastEvent: 'Seat exited. Course cleared.' };
    }
    if (action.type === 'board' && state.mode === 'ashore') {
      return { mode: 'manual', destination: null, lastEvent: 'Boarded. Manual control.' };
    }
    if (state.mode === 'ashore') return state;
    if (action.type === 'course' && destinations.includes(action.destination)) {
      return { mode: 'automatic', destination: action.destination, lastEvent: 'Automatic course started.' };
    }
    if (state.mode === 'automatic' && ['cancel', 'steer', 'arrive'].includes(action.type)) {
      const lastEvent = action.type === 'arrive' ? `Arrived at ${state.destination}.`
        : action.type === 'steer' ? 'Manual control engaged.' : 'Course cancelled.';
      return { mode: 'manual', destination: null, lastEvent };
    }
    return state;
  }
  function status(state, explicit) {
    if (state.mode === 'ashore') return 'Not at the helm';
    if (state.mode === 'manual') return 'Manual helm';
    return explicit ? `Auto-sailing to ${state.destination}. Steer to take over.` : `${state.destination} • 240m`;
  }
  return { destinations, create, transition, status };
});
