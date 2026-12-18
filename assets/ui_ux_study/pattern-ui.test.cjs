const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const PatternModel = require("./pattern-model.js");

class Element {
  constructor(attrs = {}) { this.attrs = attrs; this.handlers = {}; }
  setAttribute(name, value) { this.attrs[name] = value; }
  getAttribute(name) { return this.attrs[name]; }
  addEventListener(name, fn) { this.handlers[name] = fn; }
  focus() { this.focused = true; this.handlers.focus?.(); }
  showModal() { this.open = true; }
}
function setup() {
  const names = ["sell", "keep", "showcase"];
  const tabs = names.map(name => new Element({ "aria-controls": `panel-${name}` }));
  const elements = Object.fromEntries(names.map(name => [`panel-${name}`, new Element()]));
  for (const id of ["sale-dialog", "review", "pattern-status", "details-dialog", "review-details", "details-title"]) elements[id] = new Element();
  const document = { querySelectorAll() { return tabs; }, getElementById(id) { return elements[id]; } };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "pattern-ui.js"), "utf8"), { document, PatternModel });
  return { tabs, elements };
}
test("focus activates the destination and updates panel visibility", () => {
  const { tabs, elements } = setup();
  let prevented = false;
  tabs[0].handlers.keydown({ key: "ArrowLeft", preventDefault() { prevented = true; } });
  assert.equal(prevented, true);
  assert.equal(tabs[2].attrs["aria-selected"], "true");
  assert.equal(tabs[2].tabIndex, 0);
  assert.equal(tabs[0].tabIndex, -1);
  assert.equal(elements["panel-showcase"].hidden, false);
  assert.equal(elements["panel-sell"].hidden, true);
});
test("horizontal tabs leave vertical arrows and Tab to the browser", () => {
  const { tabs } = setup();
  for (const key of ["ArrowUp", "ArrowDown", "Tab"]) {
    tabs[0].handlers.keydown({ key, preventDefault() { assert.fail("unexpected interception"); } });
  }
});
test("dialog feedback distinguishes confirmation and cancellation", () => {
  const { elements } = setup();
  elements.review.handlers.click();
  assert.equal(elements["sale-dialog"].open, true);
  elements["sale-dialog"].returnValue = "confirm";
  elements["sale-dialog"].handlers.close();
  assert.match(elements["pattern-status"].textContent, /confirmed/);
  assert.equal(elements.review.focused, true);
  elements["sale-dialog"].returnValue = "";
  elements["sale-dialog"].handlers.close();
  assert.match(elements["pattern-status"].textContent, /canceled/);
});
test("structured dialog focuses its heading and returns to its own trigger", () => {
  const { elements } = setup();
  elements["review-details"].handlers.click();
  assert.equal(elements["details-dialog"].open, true);
  assert.equal(elements["details-title"].focused, true);
  elements["details-dialog"].returnValue = "";
  elements["details-dialog"].handlers.close();
  assert.equal(elements["review-details"].focused, true);
  assert.match(elements["pattern-status"].textContent, /canceled/);
});
