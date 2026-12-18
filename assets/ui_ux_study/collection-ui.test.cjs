// Adapter tests with a minimal DOM double. These do not test browser rendering.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const model = require("./collection-model.js");

class Element {
  constructor(tag) {
    this.tag = tag;
    this.children = [];
    this.handlers = {};
    this.textContent = "";
    this.value = "";
    this.hidden = false;
  }
  addEventListener(type, handler) { this.handlers[type] = handler; }
  dispatch(type, event = {}) { this.handlers[type]?.(event); }
  append(...children) { this.children.push(...children); }
  replaceChildren(...children) { this.children = children; }
  focus() { this.focused = true; }
}
function setup() {
  const ids = ["filters", "collection-list", "result-count", "no-results", "recover-filters", "query", "zone", "rarity", "discovery"];
  const elements = Object.fromEntries(ids.map(id => [id, new Element(id)]));
  for (const id of ["zone", "rarity", "discovery"]) elements[id].value = "All";
  const callbacks = [];
  elements.filters.reset = () => {
    elements.filters.dispatch("reset");
    elements.query.value = "";
    for (const id of ["zone", "rarity", "discovery"]) elements[id].value = "All";
  };
  const document = {
    getElementById: id => {
      assert.ok(elements[id], `Unknown element ${id}`);
      return elements[id];
    },
    createElement: tag => new Element(tag),
  };
  const script = fs.readFileSync(path.join(__dirname, "collection-ui.js"), "utf8");
  vm.runInNewContext(script, { document, CollectionModel: model, setTimeout: fn => callbacks.push(fn) });
  return { elements, callbacks };
}
test("initial render exposes count and all result rows", () => {
  const { elements: e } = setup();
  assert.equal(e["collection-list"].children.length, 12);
  assert.equal(e["result-count"].textContent, "12 of 12 species");
  assert.equal(e["no-results"].hidden, true);
});
test("combined filters update count, rows and empty state", () => {
  const { elements: e } = setup();
  e.zone.value = "Sunny Island";
  e.discovery.value = "Undiscovered";
  e.filters.dispatch("change");
  assert.equal(e["collection-list"].children[0].children[0].textContent, "Cove Goby");
  assert.equal(e["result-count"].textContent, "1 of 12 species");
  e.query.value = "missing";
  e.filters.dispatch("input");
  assert.equal(e["collection-list"].children.length, 0);
  assert.equal(e["no-results"].hidden, false);
  assert.equal(e["result-count"].textContent, "0 of 12 species");
});
test("reset renders after the form's default values are restored", () => {
  const { elements: e, callbacks } = setup();
  e.query.value = "Silver";
  e.filters.dispatch("input");
  e.filters.dispatch("reset");
  // Native form reset occurs after the reset event.
  e.query.value = "";
  callbacks.shift()();
  assert.equal(e["collection-list"].children.length, 12);
  assert.equal(e["no-results"].hidden, true);
});
test("submitting the filter form does not navigate away", () => {
  const { elements: e } = setup();
  let prevented = false;
  e.filters.dispatch("submit", { preventDefault() { prevented = true; } });
  assert.equal(prevented, true);
});
test("empty-state recovery resets filters and returns focus to search", () => {
  const { elements: e, callbacks } = setup();
  e.query.value = "missing";
  e.zone.value = "Sunny Island";
  e.filters.dispatch("input");
  assert.equal(e["no-results"].hidden, false);
  e["recover-filters"].dispatch("click");
  assert.equal(e.query.focused, true);
  callbacks.shift()();
  assert.equal(e["collection-list"].children.length, 12);
  assert.equal(e["no-results"].hidden, true);
});
