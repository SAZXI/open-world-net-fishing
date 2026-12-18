const { test } = require('node:test');
const assert = require('node:assert/strict');
const model = require('./privacy-model.js');
const act = (state, type, extra = {}) => model.transition(state, { type, ...extra });
test('optional collection starts off and requires confirmed opt-in', () => {
  let state = model.create();
  assert.equal(model.enabled(state, 'analytics'), false);
  state = act(state, 'edit', { key: 'analytics', value: true });
  assert.equal(model.enabled(state, 'analytics'), false);
  state = act(act(state, 'save'), 'deliver', { mode: 'success' });
  assert.equal(model.enabled(state, 'analytics'), true);
  assert.equal(model.enabled(state, 'diagnostics'), false);
  state = act(state, 'edit', { key: 'analytics', value: false });
  assert.equal(model.enabled(state, 'analytics'), false);
});
test('lost response requires reconciliation and never enables collection early', () => {
  let state = act(model.create(), 'edit', { key: 'diagnostics', value: true });
  state = act(act(state, 'save'), 'deliver', { mode: 'lost_response' });
  assert.equal(state.server.diagnostics, true);
  assert.equal(model.enabled(state, 'diagnostics'), false);
  state = act(state, 'check');
  assert.equal(model.enabled(state, 'diagnostics'), true);
});
test('lost request can be checked or retried with the same identity', () => {
  let state = act(model.create(), 'edit', { key: 'analytics', value: true });
  state = act(act(state, 'save'), 'deliver', { mode: 'lost_request' });
  const id = state.request.id;
  const retry = act(state, 'retry');
  assert.equal(retry.request.id, id);
  state = act(state, 'check');
  assert.equal(state.phase, 'editing');
  assert.equal(model.changed(state), true);
  assert.equal(model.enabled(state, 'analytics'), false);
});
test('revocation stops local collection while server outcome is uncertain', () => {
  let state = act(model.create(), 'edit', { key: 'analytics', value: true });
  state = act(act(state, 'save'), 'deliver', { mode: 'success' });
  state = act(state, 'edit', { key: 'analytics', value: false });
  state = act(act(state, 'save'), 'deliver', { mode: 'lost_request' });
  assert.equal(state.server.analytics, true);
  assert.equal(model.enabled(state, 'analytics'), false);
  assert.equal(act(state, 'edit', { key: 'analytics', value: true }), state);
});
