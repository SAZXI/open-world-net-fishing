const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const BoatMode = require('./boat-mode.js');
test('HUD reflects course, cancellation, exit and return', () => {
  const elements = new Map();
  function get(id) {
    if (!elements.has(id)) elements.set(id, {
      value: 'Deep Reef', handlers: {},
      addEventListener(type, fn) { this.handlers[type] = fn; },
      focus() { this.focused = true; },
    });
    return elements.get(id);
  }
  vm.runInNewContext(fs.readFileSync(require.resolve('./boat-hud.js'), 'utf8'), {
    BoatMode, document: { getElementById: get },
  });
  const click = id => get(id).handlers.click();
  assert.equal(get('mode-title').textContent, 'Manual helm');
  click('set-course');
  assert.equal(get('mode-title').textContent, 'Auto-sailing');
  assert.match(get('mode-detail').textContent, /Deep Reef/);
  assert.equal(get('cancel-course').hidden, false);
  click('cancel-course');
  assert.equal(get('course-controls').hidden, false);
  assert.equal(get('hud-destination').focused, true);
  click('simulate-exit');
  assert.equal(get('mode-title').textContent, 'Not at the helm');
  click('simulate-board');
  assert.equal(get('mode-title').textContent, 'Manual helm');
});
test('HUD references existing local assets and unique control IDs', () => {
  const html = fs.readFileSync(require.resolve('./boat-hud.html'), 'utf8');
  const ids = [...html.matchAll(/\bid="([^"]+)"/g)].map(match => match[1]);
  assert.equal(new Set(ids).size, ids.length);
  for (const id of ['mode-title', 'mode-detail', 'set-course', 'cancel-course', 'hud-status', 'hud-destination']) {
    assert.ok(ids.includes(id));
  }
  for (const file of ['boat-hud.css', 'boat-hud.js', 'boat-mode.js', 'boat-scene.svg']) {
    assert.ok(fs.existsSync(require.resolve('./' + file)));
  }
});
