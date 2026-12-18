const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const model = require('./quest-dialog-model.js');

test('quest transitions require acceptance, collection and review', () => {
  let s = model.create();
  assert.equal(model.transition(s, 'confirm'), s);
  s = model.transition(s, 'accept');
  for (let i = 0; i < 3; i++) s = model.transition(s, 'catch');
  assert.deepEqual(s, { phase: 'ready', count: 3 });
  assert.equal(model.transition(s, 'catch'), s);
  s = model.transition(s, 'review');
  assert.equal(model.transition(s, 'back').phase, 'ready');
  s = model.transition(s, 'confirm');
  assert.equal(s.phase, 'complete');
  assert.equal(model.transition(s, 'confirm'), s);
});
test('proportional scale matches the studied viewports', () => {
  assert.equal(model.scale(1280, 720), 1);
  assert.equal(model.scale(750, 381), .635);
  assert.ok(Math.abs(model.scale(666, 374) - 374 / 600) < 1e-9);
  assert.equal(model.scale(200, 200), .55);
  assert.throws(() => model.scale(0, 300));
});
test('interface keeps the collecting state on close and reopen', () => {
  const ids = 'dialog open heading dialogue long-copy count bar consequence back action catch scene layout text-size viewport close measure status reset'.split(' ');
  const elements = Object.fromEntries(ids.map(id => [id, { dataset: {}, handlers: {},
    style: { setProperty() {} }, clientWidth: 750, value: '', checked: false,
    setAttribute(k, v) { this[k] = v; }, addEventListener(k, f) { this.handlers[k] = f; },
    getBoundingClientRect() { return { width: 44, height: 44 }; }, focus() { this.focused = true; },
    click() { this.handlers.click?.(); } }]));
  elements.layout.value = 'adaptive'; elements.viewport.value = 'modern';
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, 'quest-dialog-study.js'), 'utf8'), {
    document: { getElementById: id => elements[id] }, QuestDialog: model,
    ResizeObserver: class { observe() {} },
  });
  elements.action.click(); elements.catch.click(); elements.close.click();
  assert.equal(elements.dialog.hidden, true); assert.equal(elements.open.focused, true);
  elements.open.click();
  assert.equal(elements.count.textContent, 'Perch in bag: 1 / 3');
  assert.equal(elements.heading.focused, true);
  elements.catch.click(); elements.catch.click();
  assert.equal(elements.action.textContent, 'Review turn-in');
  elements.action.click(); elements.back.click();
  assert.equal(elements.action.textContent, 'Review turn-in');
});
