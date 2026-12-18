const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const model = require('./catch-reveal.js');

test('a stale timeout cannot remove a newer catch', () => {
  let state = model.catchFish(model.create(), model.samples[0]);
  const first = state.visible.id;
  state = model.catchFish(state, model.samples[1]);
  assert.equal(model.expire(state, first), state);
  assert.equal(model.expire(state, state.visible.id).visible, null);
});
test('persistent results remain until dismissed or replaced', () => {
  const state = model.catchFish(model.create('persistent'), model.samples[0]);
  assert.equal(model.expire(state, state.visible.id), state);
  assert.equal(model.dismiss(state).visible, null);
  assert.equal(model.catchFish(state, model.samples[1]).visible.name, model.samples[1].name);
});
test('history retains the ten most recent catches after dismissal', () => {
  let state = model.create('history');
  for (let i = 0; i < 12; i++) state = model.catchFish(state, model.samples[i % 3]);
  state = model.dismiss(state);
  assert.equal(state.visible, null);
  assert.equal(state.history.length, 10);
  assert.equal(state.history[0].id, 12);
  assert.equal(state.history[9].id, 3);
  assert.throws(() => model.create('invalid'), RangeError);
  assert.throws(() => model.catchFish(state, {}), TypeError);
});
test('study controls switch modes, dismiss and honor reduced motion', () => {
  const elements = {};
  const get = id => elements[id] ??= {
    dataset: {}, handlers: {}, style: { setProperty() {} }, value: '', checked: false,
    addEventListener(name, fn) { this.handlers[name] = fn; },
    getBoundingClientRect() { return { width: 666, height: 374 }; },
    replaceChildren(...items) { this.children = items; },
    focus() { this.focused = true; },
    fire(name) { this.handlers[name](); }
  };
  get('mode').value = 'transient'; get('width').value = '666'; get('sample').value = '0';
  const timers = new Map(); let serial = 0;
  const media = { matches: false, addEventListener() {} };
  vm.runInNewContext(fs.readFileSync(require.resolve('./catch-reveal-ui.js'), 'utf8'), {
    CatchReveal: model, matchMedia: () => media,
    document: { getElementById: get, createElement: () => ({}) },
    ResizeObserver: class { observe() {} },
    setTimeout(fn) { timers.set(++serial, fn); return serial; },
    clearTimeout(id) { timers.delete(id); }
  });
  get('catch').fire('click');
  const old = [...timers.values()][0];
  get('sample').value = '1'; get('catch').fire('click'); old();
  assert.equal(get('result-name').textContent, model.samples[1].name);
  get('mode').value = 'history'; get('mode').fire('change');
  assert.equal(timers.size, 0);
  get('catch').fire('click'); get('dismiss').fire('click');
  assert.equal(get('result').hidden, true);
  assert.equal(get('history-list').children.length, 1);
  assert.equal(get('catch').focused, true);
  get('reduce').checked = true; get('reduce').fire('change');
  assert.equal(get('scene').dataset.reduce, 'true');
});
