const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const ListDetail = require('./list-detail.js');
function setup(hash = '') {
  const nodes = new Map(), handlers = {};
  let active = null;
  class Element {
    constructor(id) { this.id = id; this.children = []; this.events = {}; this.attrs = {}; this.dataset = {}; }
    append(child) { this.children.push(child); }
    addEventListener(type, fn) { this.events[type] = fn; }
    setAttribute(key, value) { this.attrs[key] = value; }
    removeAttribute(key) { delete this.attrs[key]; }
    contains(node) { return node === this || this.children.some(child => child.contains?.(node)); }
    focus() { active = this; }
  }
  const get = id => { if (!nodes.has(id)) nodes.set(id, new Element(id)); return nodes.get(id); };
  const media = { matches: false, addEventListener(type, fn) { handlers.resize = fn; } };
  const location = { hash, pathname: '/list-detail.html', search: '' };
  const history = { state: null, entries: [],
    pushState(state, _, url) { this.entries.push(location.hash); this.state = state; location.hash = url; },
    replaceState(state, _, url) { this.state = state; location.hash = url.startsWith('#') ? url : ''; },
    back() { location.hash = this.entries.pop() || ''; this.state = null; handlers.popstate(); },
  };
  const window = { location, history, matchMedia: () => media, addEventListener(type, fn) { handlers[type] = fn; } };
  const document = { getElementById: get, createElement: tag => new Element(tag), createTextNode: text => ({ text }), get activeElement() { return active; } };
  vm.runInNewContext(fs.readFileSync(require.resolve('./list-detail-ui.js'), 'utf8'), { ListDetail, window, document, URLSearchParams });
  return { get, handlers, history, location, document };
}
test('selection survives resize and Back restores the list', () => {
  const { get, handlers, location, document } = setup();
  const button = get('species-list').children[2].children[0];
  button.events.click();
  assert.equal(location.hash, '#species=ray');
  assert.equal(get('list-pane').hidden, true);
  handlers.resize({ matches: true });
  assert.equal(get('list-pane').hidden, false);
  assert.equal(get('detail-title').textContent, 'Lantern Ray');
  handlers.resize({ matches: false });
  get('back-list').events.click();
  assert.equal(get('list-pane').hidden, false);
  assert.equal(document.activeElement, button);
});
test('direct links can return to the list without leaving the page', () => {
  const { get, location } = setup('#species=perch');
  assert.equal(get('detail-title').textContent, 'Harbor Perch');
  get('back-list').events.click();
  assert.equal(location.hash, '');
  assert.equal(get('list-pane').hidden, false);
});
