const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const model = require("./daily-practice.js");
function setup() {
  function element() {
    return { textContent: "", hidden: false, checked: false, attrs: {}, handlers: {}, children: [],
      setAttribute(k, v) { this.attrs[k] = v; },
      addEventListener(k, fn) { this.handlers[k] = fn; },
      append(...nodes) { this.children.push(...nodes); },
      focus() { this.focused = true; },
      click() { this.handlers.click?.(); } };
  }
  const ids = "open-panel close-panel task-panel panel-title panel-list panel-scroll-hint panel-daily panel-weekly panel-summary panel-all panel-status panel-fail panel-lost panel-check panel-complete panel-reset".split(" ");
  const e = Object.fromEntries(ids.map(id => [id, element()]));
  const timers = [];
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "task-panel-ui.js"), "utf8"), {
    document: { getElementById: id => e[id], createElement: element },
    DailyPractice: model, setTimeout: fn => timers.push(fn),
  });
  return { e, timers };
}
test("opening and closing returns focus to the trigger", () => {
  const { e } = setup();
  e["open-panel"].click();
  assert.equal(e["task-panel"].hidden, false);
  assert.equal(e["panel-title"].focused, true);
  e["close-panel"].click();
  assert.equal(e["task-panel"].hidden, true);
  assert.equal(e["open-panel"].focused, true);
});

test("scroll hints reflect the visible part of the task list", () => {
  const { e } = setup();
  const list = e["panel-list"], hint = e["panel-scroll-hint"];
  Object.assign(list, { clientHeight: 100, scrollHeight: 260, scrollTop: 0 });
  e["open-panel"].click();
  assert.equal(hint.hidden, false);
  assert.equal(hint.textContent, "More tasks below");
  list.scrollTop = 80;
  list.handlers.scroll();
  assert.equal(hint.textContent, "More tasks above and below");
  list.scrollTop = 160;
  list.handlers.scroll();
  assert.equal(hint.textContent, "More tasks above");
  list.scrollHeight = 100;
  list.scrollTop = 0;
  list.handlers.scroll();
  assert.equal(hint.hidden, true);
});
test("a failed claim preserves rewards and prevents duplicate submission", () => {
  const { e, timers } = setup();
  e["panel-fail"].checked = true;
  e["panel-all"].click();
  e["panel-all"].click();
  assert.equal(timers.length, 1);
  assert.equal(e["panel-all"].textContent, "Claiming…");
  timers.shift()();
  assert.match(e["panel-status"].textContent, /failed/);
  assert.match(e["panel-summary"].textContent, /2 rewards ready/);
  e["panel-all"].click();
  timers.shift()();
  assert.match(e["panel-status"].textContent, /Claimed 2 daily/);
});
test("switching period during a claim preserves the request scope", () => {
  const { e, timers } = setup();
  e["panel-all"].click();
  e["panel-weekly"].click();
  timers.shift()();
  assert.match(e["panel-status"].textContent, /Claimed 2 daily/);
  assert.match(e["panel-summary"].textContent, /4 rewards ready/);
  assert.equal(e["panel-weekly"].attrs["aria-pressed"], "true");
});
test("a lost response requires reconciliation and cannot duplicate a claim", () => {
  const { e, timers } = setup();
  e["panel-lost"].checked = true;
  e["panel-all"].click();
  timers.shift()();
  assert.match(e["panel-status"].textContent, /unknown/);
  assert.equal(e["panel-check"].hidden, false);
  e["panel-all"].click();
  assert.equal(timers.length, 0);
  e["panel-check"].click();
  assert.match(e["panel-status"].textContent, /Claim confirmed.*2 daily/);
  assert.match(e["panel-summary"].textContent, /0 rewards ready/);
  assert.equal(e["panel-check"].hidden, true);
  assert.equal(e["panel-status"].focused, true);
});
test("a reset during a pending request rejects the older generation", () => {
  const { e, timers } = setup();
  e["panel-all"].click();
  e["panel-reset"].click();
  timers.shift()();
  assert.match(e["panel-status"].textContent, /Period reset/);
  assert.match(e["panel-summary"].textContent, /0\/3 completed/);
});
