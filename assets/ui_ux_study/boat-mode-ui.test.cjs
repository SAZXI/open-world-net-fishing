const { test } = require('node:test');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
const BoatMode = require('./boat-mode.js');
test('controls reflect mode and status through takeover and reboarding', () => {
  const elements = new Map();
  function get(id) {
    if (!elements.has(id)) elements.set(id, {
      value: 'Deep Reef', checked: id === 'explicit', listeners: {},
      addEventListener(type, fn) { this.listeners[type] = fn; },
      focus() { this.focused = true; },
    });
    return elements.get(id);
  }
  vm.runInNewContext(fs.readFileSync(require.resolve('./boat-mode-ui.js'), 'utf8'), {
    BoatMode, document: { getElementById: get },
  });
  const click = id => get(id).listeners.click();
  assert.equal(get('steer').disabled, true);
  click('course');
  assert.match(get('boat-status').textContent, /Auto-sailing to Deep Reef/);
  assert.equal(get('steer').disabled, false);
  get('explicit').checked = false;
  get('explicit').listeners.change();
  assert.match(get('boat-status').textContent, /Deep Reef/);
  click('steer');
  assert.equal(get('boat-status').textContent, 'Manual helm');
  click('exit');
  assert.equal(get('course').disabled, true);
  click('board');
  assert.equal(get('course').disabled, false);
});
