const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const LoadingStudy = require("./loading-study-model.js");
function setup() {
  const ids = ["collection", "delay", "fail", "presentation", "start", "skeleton", "selection",
    "record", "feedback", "announcement", "time", "log", "reset"];
  const make = () => ({
    value: "", textContent: "", hidden: false, checked: false, handlers: {}, children: [],
    addEventListener(type, handler) { this.handlers[type] = handler; },
    click() { this.handlers.click(); },
    change() { this.handlers.change(); },
    replaceChildren() { this.children = []; },
    appendChild(child) { this.children.push(child); }
  });
  const elements = Object.fromEntries(ids.map(id => [id, make()]));
  const steps = [100, 400, 1000, 5000].map(step => ({ ...make(), dataset: { step: String(step) } }));
  elements.collection.value = "Reef";
  elements.delay.value = "900";
  elements.presentation.value = "skeleton";
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "loading-study-ui.js"), "utf8"), {
    LoadingStudy, document: { getElementById: id => elements[id],
      querySelectorAll: () => steps, createElement: make }
  });
  return { elements, steps };
}
test("skeleton follows loading state and presentation without changing the request", () => {
  const { elements: e, steps } = setup();
  assert.equal(e.skeleton.hidden, true);
  e.start.click();
  steps[1].click();
  assert.equal(e.skeleton.hidden, false);
  assert.match(e.feedback.textContent, /Loading/);
  e.presentation.value = "text";
  e.presentation.change();
  assert.equal(e.skeleton.hidden, true);
  steps[2].click();
  assert.match(e.record.textContent, /8 catches/);
});
test("refresh retains the previous record without showing a skeleton", () => {
  const { elements: e, steps } = setup();
  e.collection.value = "Coast";
  e.fail.checked = true;
  e.start.click();
  steps[1].click();
  assert.equal(e.skeleton.hidden, true);
  assert.match(e.record.textContent, /12 catches/);
  steps[2].click();
  assert.match(e.feedback.textContent, /failed.*out of date/);
});
test("fast reads skip pending announcements and slow reads announce meaningful changes", () => {
  const { elements: e, steps } = setup();
  e.delay.value = "80";
  e.start.click();
  assert.equal(e.announcement.textContent, "");
  steps[0].click();
  assert.match(e.announcement.textContent, /ready/);
  e.delay.value = "900";
  e.collection.value = "Coast";
  e.start.click();
  steps[1].click();
  assert.match(e.announcement.textContent, /Refreshing/);
  steps[2].click();
  assert.match(e.announcement.textContent, /ready/);
});
