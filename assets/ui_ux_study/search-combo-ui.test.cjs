const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const SearchCombo = require('./search-combo.js');
test('keyboard selection ignores stale replies and preserves input focus semantics', () => {
  class Element {
    constructor() { this.attrs = {}; this.events = {}; this.children = []; this.value = ''; this.textContent = ''; }
    setAttribute(k, v) { this.attrs[k] = v; }
    removeAttribute(k) { delete this.attrs[k]; }
    addEventListener(k, fn) { this.events[k] = fn; }
    replaceChildren() { this.children = []; }
    append(child) { this.children.push(child); }
    scrollIntoView() {}
    focus() { this.focused = true; }
  }
  const nodes = new Map(), timers = [];
  const get = id => { if (!nodes.has(id)) nodes.set(id, new Element()); return nodes.get(id); };
  const document = { getElementById: get, createElement: () => new Element() };
  vm.runInNewContext(fs.readFileSync(require.resolve('./search-combo-ui.js'), 'utf8'), {
    SearchCombo, document, setTimeout(fn) { timers.push(fn); },
  });
  const input = get('fish-query');
  input.value = 's'; input.events.input();
  input.value = 'silver'; input.events.input();
  timers[1]();
  assert.equal(input.attrs['aria-expanded'], 'true');
  assert.equal(get('fish-options').children.length, 1);
  timers[0]();
  assert.equal(get('fish-options').children[0].textContent, 'Silver Minnow');
  let prevented = false;
  const key = key => input.events.keydown({ key, preventDefault() { prevented = true; } });
  key('ArrowDown');
  assert.equal(input.attrs['aria-activedescendant'], 'option-minnow');
  key('Enter');
  assert.equal(prevented, true);
  assert.equal(input.value, 'Silver Minnow');
  assert.equal(input.attrs['aria-expanded'], 'false');
  assert.equal(input.attrs['aria-activedescendant'], undefined);
});
