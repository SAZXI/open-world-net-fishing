const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const MotionCurve = require('./motion-curve.js');

function setup() {
  const elements = new Map();
  function eventTarget() {
    return { listeners: {}, addEventListener(name, fn) { this.listeners[name] = fn; },
      fire(name) { this.listeners[name](); }, setAttribute(name, value) { this[name] = String(value); }, style: {} };
  }
  const get = id => {
    if (!elements.has(id)) elements.set(id, eventTarget());
    return elements.get(id);
  };
  get('curve').value = 'ease-out'; get('duration').value = '240'; get('scrub').value = '0';
  const media = eventTarget(); media.matches = false;
  let now = 0, next = 0;
  const frames = new Map();
  const context = { MotionCurve, document: { getElementById: get }, matchMedia: () => media,
    performance: { now: () => now },
    requestAnimationFrame(fn) { frames.set(++next, fn); return next; },
    cancelAnimationFrame(id) { frames.delete(id); } };
  vm.runInNewContext(fs.readFileSync(require.resolve('./motion-study.js'), 'utf8'), context);
  function advance(ms) {
    now += ms;
    const pending = [...frames.values()]; frames.clear();
    pending.forEach(fn => fn(now));
  }
  return { get, media, frames, advance };
}
test('preview reverses from its displayed position and respects system preference', () => {
  const { get, media, frames, advance } = setup();
  get('toggle').fire('click'); advance(90);
  const before = get('marker').style.left;
  get('toggle').fire('click');
  assert.equal(get('marker').style.left, before);
  assert.equal(get('toggle')['aria-pressed'], 'false');
  advance(240); assert.equal(get('marker').style.left, '0%');
  get('toggle').fire('click'); advance(50);
  media.matches = true; media.fire('change');
  assert.equal(get('marker').style.left, '100%'); assert.equal(frames.size, 0);
  get('toggle').fire('click');
  assert.equal(get('marker').style.left, '0%'); assert.equal(frames.size, 0);
});
test('scrubbing updates the graph and settings settle the preview', () => {
  const { get, frames } = setup();
  get('curve').value = 'linear'; get('curve').fire('change');
  get('scrub').value = '50'; get('scrub').fire('input');
  assert.equal(get('readout').textContent, '50% time · 50.0% distance');
  get('toggle').fire('click'); get('duration').fire('change');
  assert.equal(get('marker').style.left, '100%'); assert.equal(frames.size, 0);
});
