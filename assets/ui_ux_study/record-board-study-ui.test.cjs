const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const RecordBoardStudy = require("./record-board-study.js");
function setup() {
  let focused = null;
  class Element {
    constructor() { this.children = []; this.attributes = {}; this.handlers = {}; this.textContent = ""; }
    setAttribute(name, value) { this.attributes[name] = value; }
    addEventListener(name, handler) { this.handlers[name] = handler; }
    fire(name, event = {}) { this.handlers[name]?.(event); }
    focus() { focused = this; this.fire("focus"); }
    append(...children) { this.children.push(...children); }
    replaceChildren(...children) { this.children = children; this.replacements = (this.replacements || 0) + 1; }
    contains(target) { return buttons.includes(target); }
  }
  const names = ["Mine", "Server", "Season"];
  const ids = ["threshold-details", "threshold-rows", "outcome", "nav-layout", "record-layout",
    ...names.flatMap(name => ["panel-" + name, "board-status-" + name, "record-rows-" + name])];
  const elements = Object.fromEntries(ids.map(id => [id, new Element()]));
  elements.outcome.value = "success";
  const buttons = names.map(tab => Object.assign(new Element(), { dataset: { tab } }));
  const refresh = names.map(tab => Object.assign(new Element(), { dataset: { refresh: tab } }));
  const tablist = new Element(), wide = new Element();
  wide.matches = false;
  const document = { getElementById: id => elements[id], querySelector: () => tablist,
    querySelectorAll: selector => selector === "[data-tab]" ? buttons : refresh, createElement: () => new Element() };
  const callbacks = [];
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "record-board-study-ui.js"), "utf8"),
    { document, window: { matchMedia: () => wide }, RecordBoardStudy, setTimeout: fn => callbacks.push(fn) });
  return { elements, buttons, refresh, tablist, wide, callbacks, focused: () => focused };
}
test("manual activation moves focus without loading or selecting another panel", () => {
  const s = setup();
  s.callbacks.shift()();
  s.buttons[0].focus();
  let prevented = false;
  s.buttons[0].fire("keydown", { key: "ArrowRight", preventDefault() { prevented = true; } });
  assert.equal(prevented, true);
  assert.equal(s.focused(), s.buttons[1]);
  assert.equal(s.buttons[0].attributes["aria-selected"], "true");
  assert.equal(s.callbacks.length, 0);
  s.buttons[1].fire("click");
  assert.equal(s.elements["panel-Server"].hidden, false);
  assert.equal(s.elements["panel-Mine"].hidden, true);
  assert.equal(s.callbacks.length, 1);
});
test("orientation follows layout and width while selection remains stable", () => {
  const s = setup();
  s.buttons[2].fire("click");
  s.callbacks.pop()();
  assert.equal(s.elements["threshold-details"].hidden, false);
  assert.equal(s.elements["threshold-rows"].children.length, 5);
  s.elements["nav-layout"].value = "adaptive";
  s.elements["nav-layout"].fire("change");
  assert.equal(s.tablist.attributes["aria-orientation"], "horizontal");
  s.wide.matches = true;
  s.wide.fire("change");
  assert.equal(s.tablist.attributes["aria-orientation"], "vertical");
  assert.equal(s.buttons[2].attributes["aria-selected"], "true");
  s.buttons[2].focus();
  s.buttons[2].fire("keydown", { key: "ArrowDown", preventDefault() {} });
  assert.equal(s.focused(), s.buttons[0]);
  s.tablist.fire("focusout", { relatedTarget: null });
  assert.equal(s.buttons[2].tabIndex, 0);
});
test("failed refresh keeps the selected panel's previous results", () => {
  const s = setup();
  s.callbacks.shift()();
  const count = s.elements["record-rows-Mine"].children.length;
  s.elements.outcome.value = "error";
  s.refresh[0].fire("click");
  assert.match(s.elements["board-status-Mine"].textContent, /previous results/);
  s.callbacks.shift()();
  assert.equal(s.elements["record-rows-Mine"].children.length, count);
  assert.match(s.elements["board-status-Mine"].textContent, /Refresh failed/);
});
test("background responses and refresh do not replace unchanged visible rows", () => {
  const s = setup();
  s.callbacks.shift()();
  const rows = s.elements["record-rows-Mine"];
  const replacements = rows.replacements;
  s.refresh[0].fire("click");
  assert.equal(rows.replacements, replacements);
  s.callbacks.shift()();
  assert.equal(rows.replacements, replacements);
  s.buttons[1].fire("click");
  s.buttons[0].fire("click");
  s.callbacks.shift()();
  assert.equal(rows.replacements, replacements);
});
