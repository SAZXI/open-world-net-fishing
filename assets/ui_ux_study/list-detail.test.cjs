const { test } = require('node:test');
const assert = require('node:assert/strict');
const model = require('./list-detail.js');
test('compact selection, widening and narrowing preserve the detail', () => {
  let state = model.create(false);
  assert.deepEqual([model.view(state).listVisible, model.view(state).detailVisible], [true, false]);
  state = model.transition(state, { type: 'select', id: 'ray' });
  assert.equal(model.view(state).backVisible, true);
  state = model.transition(state, { type: 'resize', wide: true });
  assert.equal(model.view(state).item.id, 'ray');
  assert.equal(model.view(state).listVisible, true);
  state = model.transition(state, { type: 'resize', wide: false });
  assert.equal(model.view(state).listVisible, false);
  assert.equal(model.view(state).item.id, 'ray');
});
test('back restores the list and remembers the return target', () => {
  const selected = model.transition(model.create(false), { type: 'select', id: 'perch' });
  const back = model.transition(selected, { type: 'back' });
  assert.equal(back.returnId, 'perch');
  assert.equal(model.view(back).detailVisible, false);
  const wide = model.transition(back, { type: 'resize', wide: true });
  assert.equal(model.view(wide).detailVisible, true);
  assert.equal(model.view(wide).item, null);
});
test('invalid selections leave the current state unchanged', () => {
  const state = model.create(true);
  assert.equal(model.transition(state, { type: 'select', id: 'missing' }), state);
});
