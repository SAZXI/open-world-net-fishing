const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const PrivacyModel = require('./privacy-model.js');
test('settings UI keeps an uncertain revocation visible until checked', () => {
  const nodes = new Map();
  function get(id) {
    if (!nodes.has(id)) nodes.set(id, { checked: false, value: '', textContent: '', events: {},
      addEventListener(type, fn) { this.events[type] = fn; }, focus() { this.focused = true; } });
    return nodes.get(id);
  }
  vm.runInNewContext(fs.readFileSync(require.resolve('./privacy-ui.js'), 'utf8'), { PrivacyModel, document: { getElementById: get } });
  const click = id => get(id).events.click();
  const edit = (id, value) => { get(id).checked = value; get(id).events.change(); };
  edit('analytics', true);
  click('save-privacy');
  get('privacy-delivery').value = 'success';
  click('deliver-privacy');
  assert.match(get('privacy-debug').textContent, /Local collection: analytics/);
  edit('analytics', false);
  click('save-privacy');
  get('privacy-delivery').value = 'lost_response';
  click('deliver-privacy');
  assert.match(get('privacy-status').textContent, /unknown/);
  assert.match(get('privacy-debug').textContent, /Local collection: off/);
  click('check-privacy');
  assert.equal(get('analytics').checked, false);
  assert.match(get('privacy-status').textContent, /saved/);
});
