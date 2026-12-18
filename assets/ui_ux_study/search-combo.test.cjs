const { test } = require('node:test');
const assert = require('node:assert/strict');
const model = require('./search-combo.js');
const fish = [{ id: 'minnow', name: 'Silver Minnow' }, { id: 'ray', name: 'Lantern Ray' }];
test('late responses cannot replace newer suggestions or reopen a dismissed list', () => {
  let state = model.transition(model.create(), { type: 'query', value: 's' });
  const old = state.token;
  state = model.transition(state, { type: 'query', value: 'silver' });
  state = model.transition(state, { type: 'result', token: state.token, items: [fish[0]] });
  assert.equal(model.transition(state, { type: 'result', token: old, items: fish }), state);
  state = model.transition(state, { type: 'dismiss' });
  assert.equal(model.transition(state, { type: 'error', token: old }), state);
});
test('manual selection requires navigation or an explicit choice', () => {
  let state = model.transition(model.create(), { type: 'query', value: 'a' });
  state = model.transition(state, { type: 'result', token: state.token, items: fish });
  assert.equal(state.active, -1);
  state = model.transition(state, { type: 'move', direction: 1 });
  assert.equal(state.active, 0);
  state = model.transition(state, { type: 'move', direction: 1 });
  state = model.transition(state, { type: 'choose', id: 'ray' });
  assert.equal(state.query, 'Lantern Ray');
  assert.equal(state.phase, 'closed');
});
test('empty results, errors and invalid choices remain distinct', () => {
  let state = model.transition(model.create(), { type: 'query', value: 'unknown' });
  state = model.transition(state, { type: 'result', token: state.token, items: [] });
  assert.equal(state.phase, 'empty');
  state = model.transition(state, { type: 'open' });
  state = model.transition(state, { type: 'error', token: state.token });
  assert.equal(state.phase, 'error');
  assert.equal(model.transition(state, { type: 'choose', id: 'ray' }), state);
});
