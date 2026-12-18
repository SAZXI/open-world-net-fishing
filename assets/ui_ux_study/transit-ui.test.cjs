const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const TransitModel = require("./transit-model.js");
class Element {
  constructor() { this.children = []; this.handlers = {}; }
  append(...children) { this.children.push(...children); }
  replaceChildren(...children) { this.children = children; }
  addEventListener(type, fn) { this.handlers[type] = fn; }
}
test("search updates results, uncertainty and empty-state recovery", () => {
  const elements = new Map();
  const document = { getElementById(id) {
    if (!elements.has(id)) elements.set(id, new Element());
    return elements.get(id);
  }, createElement() { return new Element(); } };
  const el = id => document.getElementById(id);
  el("earliest").value = "540";
  el("step-free").checked = false;
  el("sort").value = "arrival";
  el("feed").value = "live";
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "transit-ui.js"), "utf8"), { document, TransitModel });
  assert.equal(el("results").children.length, 2);
  assert.ok(el("excluded").children.some(item => /1 min available, 5 min required/.test(item.textContent)));
  const submit = () => el("search-form").handlers.submit({ preventDefault() {} });
  el("feed").value = "offline";
  el("earliest").value = "560";
  submit();
  assert.equal(el("results").children.length, 0);
  assert.equal(el("exclusion-details").open, true);
  assert.match(el("journey-status").textContent, /unavailable.*Excluded routes.*earlier departure/);
});
