const { test } = require('node:test');
const assert = require('node:assert/strict');
const { create, transition: act, visible } = require('./notification-study.cjs');
const event = (s, id, kind) => act(s, { type: 'event', id, kind, message: id });
test('urgent information survives a modal and stays available until resolved', () => {
  let s = act(create(), { type: 'modal', open: true });
  s = event(s, 'receipt', 'urgent');
  assert.equal(visible(s).inlineUrgent.length, 1);
  s = act(s, { type: 'modal', open: false });
  assert.equal(visible(s).banner.id, 'receipt');
  s = act(s, { type: 'tick', now: 100000 });
  assert.equal(visible(s).banner.id, 'receipt');
  s = act(s, { type: 'resolve', id: 'receipt' });
  assert.equal(visible(s).banner, null);
  assert.equal(visible(s).history[0].resolved, true);
});
test('urgent messages preempt transient banners and duplicates do not repeat', () => {
  let s = event(create(), 'sale', 'info');
  s = event(s, 'check', 'urgent');
  assert.equal(visible(s).banner.id, 'check');
  assert.equal(event(s, 'check', 'urgent'), s);
  s = act(s, { type: 'modal', open: true });
  s = act(s, { type: 'modal', open: false });
  assert.equal(visible(s).banner.id, 'check');
});
test('transient messages expire but remain in history', () => {
  let s = event(create(), 'bag', 'action');
  s = act(s, { type: 'tick', now: 5000 });
  assert.equal(visible(s).banner, null);
  assert.equal(visible(s).history.length, 1);
  assert.throws(() => act(s, { type: 'tick', now: 1 }), RangeError);
});
