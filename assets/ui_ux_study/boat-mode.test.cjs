const { test } = require('node:test');
const assert = require('node:assert/strict');
const model = require('./boat-mode.js');
const start = () => model.transition(model.create(), { type: 'course', destination: 'Deep Reef' });
test('course selection shows the destination in both presentations', () => {
  const state = start();
  assert.equal(state.mode, 'automatic');
  assert.match(model.status(state, false), /Deep Reef/);
  assert.match(model.status(state, true), /Auto-sailing.*Deep Reef/);
});
test('cancel, steer and arrive return to manual with distinct feedback', () => {
  for (const type of ['cancel', 'steer', 'arrive']) {
    const state = model.transition(start(), { type });
    assert.equal(state.mode, 'manual');
    assert.equal(state.destination, null);
    assert.ok(state.lastEvent);
  }
});
test('exiting clears the course and boarding does not resume it', () => {
  const ashore = model.transition(start(), { type: 'exit' });
  assert.equal(model.transition(ashore, { type: 'course', destination: 'Deep Reef' }), ashore);
  assert.equal(model.transition(ashore, { type: 'board' }).mode, 'manual');
});
test('invalid actions and destinations leave state unchanged', () => {
  const state = model.create();
  assert.equal(model.transition(state, { type: 'course', destination: 'unknown' }), state);
  assert.equal(model.transition(state, { type: 'arrive' }), state);
});
