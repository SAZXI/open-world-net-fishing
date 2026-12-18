const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const model = require('./net-timing.js');

test('default and resisting windows follow source widths and caps', () => {
  const base = model.windowSpec(.63);
  assert.equal(base.duration, 1.4);
  assert.equal(base.perfect, .08);
  assert.equal(base.good, .19);
  assert.ok(Math.abs(model.windowSpec(.63, true).perfect - .064) < 1e-9);
  assert.equal(model.windowSpec(.63, false, 10).good, .30);
  assert.throws(() => model.windowSpec(.9), RangeError);
});
test('server grades received time and applies the grace limit', () => {
  const w = model.windowSpec(.63);
  const at = progress => progress * w.duration;
  assert.equal(model.grade(w, at(.63)), 'Perfect');
  assert.equal(model.grade(w, at(.75)), 'Good');
  assert.equal(model.grade(w, at(.3)), 'Miss');
  assert.equal(model.grade(w, at(.63) + .2), 'Good');
  assert.equal(model.grade(w, w.duration + w.grace + .001), 'Miss');
  assert.equal(model.grade(w, -.01), 'Miss');
  assert.equal(model.progress(w, 10), 1);
  assert.throws(() => model.grade(w, NaN), RangeError);
});
test('interface waits for simulated receipt and accepts one submission', () => {
  const elements = {};
  const get = id => elements[id] ??= {
    style: {}, handlers: {}, checked: false, value: '',
    addEventListener(name, fn) { this.handlers[name] = fn; },
    focus() {}, fire(name) { this.handlers[name](); }
  };
  get('center').value = '.63'; get('delay').value = '150';
  let now = 0, frame, timer;
  const document = { getElementById: get, addEventListener() {}, activeElement: null };
  vm.runInNewContext(fs.readFileSync(require.resolve('./net-timing-ui.js'), 'utf8'), {
    NetTiming: model, document, performance: { now: () => now },
    requestAnimationFrame(fn) { frame = fn; return 1; }, cancelAnimationFrame() { frame = null; },
    setTimeout(fn, delay) { timer = fn; assert.equal(delay, 150); return 2; }
  });
  get('start').fire('click'); assert.equal(get('submit').disabled, false);
  now = 882; frame(now);
  assert.equal(get('cursor').style.left, '63%');
  get('submit').fire('click'); assert.equal(get('submit').disabled, true);
  assert.match(get('status').textContent, /Waiting/);
  timer(); assert.match(get('status').textContent, /Result Good/);
  assert.equal(get('start').disabled, false);
});
