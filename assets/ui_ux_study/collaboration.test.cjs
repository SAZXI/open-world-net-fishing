const { test } = require('node:test');
const assert = require('node:assert/strict');
const model = require('./collaboration.js');
const act = (state, actor, type, extra = {}) => model.transition(state, { actor, type, ...extra });
const edit = (s, actor, field, value) => act(s, actor, 'edit', { field, value });
test('independent edits merge without overwriting another field', () => {
  let s = model.create();
  s = edit(s, 'Ari', 'destination', 'Bluewide');
  s = edit(s, 'Bo', 'time', '10:00');
  s = act(act(s, 'Ari', 'save'), 'Bo', 'save');
  assert.deepEqual(s.server.values, { destination: 'Bluewide', time: '10:00' });
  assert.equal(s.log.length, 2);
});
test('conflicting changes require review and a second save', () => {
  let s = edit(model.create(), 'Ari', 'destination', 'Bluewide');
  s = edit(s, 'Bo', 'destination', 'Sunny Island');
  s = act(act(s, 'Ari', 'save'), 'Bo', 'save');
  assert.deepEqual(s.editors.Bo.conflict, ['destination']);
  assert.equal(s.server.values.destination, 'Bluewide');
  s = act(s, 'Bo', 'rebase');
  assert.equal(s.server.values.destination, 'Bluewide');
  s = act(s, 'Bo', 'save');
  assert.equal(s.server.values.destination, 'Sunny Island');
});
test('undo cannot erase another editor’s later change or an unsaved draft', () => {
  let s = act(edit(model.create(), 'Ari', 'destination', 'Bluewide'), 'Ari', 'save');
  s = act(s, 'Bo', 'reload');
  s = act(edit(s, 'Bo', 'destination', 'Sunny Island'), 'Bo', 'save');
  s = act(s, 'Ari', 'undo');
  assert.equal(s.server.values.destination, 'Sunny Island');
  assert.match(s.editors.Ari.error, /Cannot undo/);
  s = edit(s, 'Ari', 'time', '11:00');
  s = act(s, 'Ari', 'undo');
  assert.equal(s.editors.Ari.draft.time, '11:00');
  assert.match(s.editors.Ari.error, /draft/);
});
test('undo preserves unrelated changes and invalid drafts cannot save', () => {
  let s = act(edit(model.create(), 'Ari', 'destination', 'Bluewide'), 'Ari', 'save');
  s = act(edit(s, 'Bo', 'time', '10:00'), 'Bo', 'save');
  s = act(s, 'Ari', 'undo');
  assert.deepEqual(s.server.values, { destination: 'Deep Reef', time: '10:00' });
  s = act(edit(s, 'Ari', 'time', ''), 'Ari', 'save');
  assert.equal(s.server.values.time, '10:00');
});
