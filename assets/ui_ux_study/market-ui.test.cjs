// Tests the adapter's state wiring. CSS rendering requires a browser.
const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const MarketModel = require("./market-model.js");

class Element {
  constructor(tag) {
    this.tag = tag;
    this.children = [];
    this.handlers = {};
    this.checked = false;
    this.hidden = false;
    this.textContent = "";
  }
  addEventListener(type, fn) { this.handlers[type] = fn; }
  setAttribute(name, value) { this[name] = value; }
  dispatch(type) { this.handlers[type]?.(); }
  append(...children) { this.children.push(...children); }
  replaceChildren(...children) { this.children = children; }
  querySelectorAll() { return this.children.flatMap(label => label.children.filter(child => child.tag === "input")); }
  focus() { this.focused = true; }
}
function setup() {
  const ids = ["fish-list", "sell", "status", "fail", "reset", "empty", "coins", "total", "activity"];
  const elements = Object.fromEntries(ids.map(id => [id, new Element(id)]));
  const callbacks = [];
  const document = {
    body: {}, activeElement: {},
    getElementById(id) { assert.ok(elements[id]); return elements[id]; },
    createElement(tag) { return new Element(tag); },
  };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "market-ui.js"), "utf8"), {
    document, MarketModel, setTimeout(fn) { callbacks.push(fn); return callbacks.length; }, clearTimeout() {},
  });
  return { elements, callbacks, document };
}
test("pending indicator and status follow sale and rejection", () => {
  const { elements: e, callbacks } = setup();
  assert.equal(e.activity.hidden, true);
  const input = e["fish-list"].querySelectorAll("input")[0];
  input.checked = true;
  input.dispatch("change");
  assert.match(e.status.textContent, /1 fish selected. Total 120 coins/);
  e.fail.checked = true;
  e.sell.dispatch("click");
  assert.equal(e.activity.hidden, false);
  assert.equal(e.status.textContent, "Sale pending.");
  assert.equal(e.sell.disabled, false);
  assert.equal(e.sell["aria-disabled"], "true");
  e.sell.dispatch("click");
  assert.equal(callbacks.length, 1);
  callbacks.shift()();
  assert.equal(e.activity.hidden, true);
  assert.match(e.status.textContent, /Sale failed/);
  assert.equal(e.sell["aria-disabled"], "false");
  assert.equal(e["fish-list"].querySelectorAll("input")[0].checked, true);
});
test("motion is opt-in to the no-preference media query and status is separate", () => {
  const css = fs.readFileSync(path.join(__dirname, "market.css"), "utf8");
  const html = fs.readFileSync(path.join(__dirname, "index.html"), "utf8");
  assert.match(css, /@media\s*\(prefers-reduced-motion:\s*no-preference\)\s*\{\s*\.activity:not\(\[hidden\]\)\s*\{\s*animation:/);
  assert.match(html, /id="activity"[^>]*aria-hidden="true"[^>]*hidden/);
  assert.match(html, /id="status"[^>]*role="status"/);
});
test("completion restores focus only when the action lost it", () => {
  for (const rejected of [false, true]) {
    const { elements: e, callbacks, document } = setup();
    const input = e["fish-list"].querySelectorAll("input")[0];
    input.checked = true;
    input.dispatch("change");
    e.fail.checked = rejected;
    e.sell.dispatch("click");
    document.activeElement = document.body;
    callbacks.shift()();
    assert.equal(Boolean(e.sell.focused), rejected);
    assert.equal(Boolean(e.status.focused), !rejected);
  }
  const { elements: e, callbacks } = setup();
  const input = e["fish-list"].querySelectorAll("input")[0];
  input.checked = true;
  input.dispatch("change");
  e.sell.dispatch("click");
  callbacks.shift()();
  assert.equal(Boolean(e.status.focused), false);
});
