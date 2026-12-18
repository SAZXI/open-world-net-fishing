const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const model = require("./quest-review.js");
function setup() {
  const make = () => ({ textContent: "", hidden: false, attributes: {}, handlers: {}, children: [],
    setAttribute(k, v) { this.attributes[k] = v; },
    addEventListener(k, f) { this.handlers[k] = f; },
    append(...nodes) { this.children.push(...nodes); }, replaceChildren() { this.children = []; },
    focus() { this.focused = true; }, click() { this.handlers.click?.(); } });
  const ids = "quest-heading review-summary fish-list retained reward consequence confirm back review-again status change-bag reset".split(" ");
  const e = Object.fromEntries(ids.map(id => [id, make()]));
  const timers = [], document = { getElementById: id => e[id], createElement: make, body: {}, activeElement: e.confirm };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "quest-review-ui.js"), "utf8"), {
    document, QuestReview: model, setTimeout: fn => timers.push(fn),
  });
  return { e, timers };
}
test("pending review stays visible and duplicate submissions are ignored", () => {
  const { e, timers } = setup();
  assert.equal(e["fish-list"].children[0].children[0].textContent, "Perch · Ordinary");
  assert.match(e["fish-list"].children[0].children[1].textContent, /0.8 kg/);
  e.confirm.click(); e.confirm.click(); e.back.click();
  assert.equal(timers.length, 1);
  assert.equal(e.confirm.hidden, false);
  assert.equal(e.confirm.attributes["aria-disabled"], "true");
  timers.shift()();
  assert.equal(e["quest-heading"].textContent, "Quest completed");
  assert.equal(e.confirm.hidden, true);
});
test("a changed bag requires review and warns when a mutated fish is selected", () => {
  const { e, timers } = setup();
  e.confirm.click(); e["change-bag"].click(); timers.shift()();
  assert.match(e.status.textContent, /bag changed/);
  assert.equal(e.confirm.hidden, true);
  e["review-again"].click();
  assert.match(e.retained.textContent, /mutated fish is included/);
  assert.equal(e["fish-list"].children.length, 3);
});
test("reset invalidates an outstanding simulated response", () => {
  const { e, timers } = setup();
  e.confirm.click(); e.reset.click(); timers.shift()();
  assert.equal(e.status.textContent, "Practice reset.");
  assert.equal(e["quest-heading"].textContent, "Review turn-in");
});
