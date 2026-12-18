// Adapter integration with a minimal DOM double. This cannot verify native rendering.
const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const RequestsModel = require("./requests-model.js");

class Element {
  constructor(tag) {
    this.tag = tag;
    this.children = [];
    this.handlers = {};
    this.attributes = {};
    this.dataset = {};
    this.textContent = "";
  }
  addEventListener(type, fn) { this.handlers[type] = fn; }
  dispatch(type) { this.handlers[type]?.({ target: this }); }
  setAttribute(key, value) { this.attributes[key] = value; }
  removeAttribute(key) { delete this.attributes[key]; }
  append(...children) { this.children.push(...children); }
  replaceChildren(...children) { this.children = children; }
  focus() { this.focused = true; }
  querySelectorAll(tag) {
    return this.children.flatMap(child => [
      ...(child.tag === tag ? [child] : []), ...child.querySelectorAll(tag),
    ]);
  }
}
function setup() {
  const ids = ["filter", "all", "rows", "selection", "resolve", "undo", "request-status",
    "head-subject", "head-priority", "head-status"];
  const elements = Object.fromEntries(ids.map(id => [id, new Element(id)]));
  const sorts = ["subject", "priority", "status"].map(key => {
    const button = new Element("button");
    button.dataset.sort = key;
    return button;
  });
  const document = {
    getElementById(id) { assert.ok(elements[id]); return elements[id]; },
    createElement(tag) { return new Element(tag); },
    querySelectorAll() { return sorts; },
  };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "requests-ui.js"), "utf8"), {
    document, RequestsModel,
  });
  return { elements, sorts };
}
test("selection, sort, resolution and undo stay synchronized", () => {
  const { elements: e, sorts } = setup();
  const checks = () => e.rows.querySelectorAll("input");
  const first = checks().find(c => c.dataset.id === "R101");
  first.checked = true;
  first.dispatch("change");
  assert.equal(e.all.indeterminate, true);
  assert.equal(e.resolve.disabled, false);
  sorts[1].dispatch("click");
  assert.equal(e["head-priority"].attributes["aria-sort"], "ascending");
  assert.equal(checks().find(c => c.dataset.id === "R101").checked, true);
  e.all.checked = true;
  e.all.dispatch("change");
  assert.equal(checks().filter(c => c.checked).length, 4);
  e.resolve.dispatch("click");
  assert.equal(checks().filter(c => !c.disabled).length, 0);
  assert.equal(e.undo.disabled, false);
  assert.equal(e["request-status"].focused, true);
  e.undo.dispatch("click");
  assert.equal(checks().filter(c => !c.disabled).length, 4);
});
test("changing filters clears hidden selections and explains the change", () => {
  const { elements: e } = setup();
  e.all.checked = true;
  e.all.dispatch("change");
  e.filter.value = "Resolved";
  e.filter.dispatch("change");
  assert.equal(e.all.disabled, true);
  assert.equal(e.resolve.disabled, true);
  assert.match(e["request-status"].textContent, /Selection cleared/);
});
