const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const model = require("./daily-practice.js");

function setup() {
  function element() {
    return { textContent: "", attributes: {}, handlers: {}, children: [], checked: false,
      setAttribute(k, v) { this.attributes[k] = v; },
      addEventListener(k, fn) { this.handlers[k] = fn; },
      append(...nodes) { this.children.push(...nodes); },
      click() { this.handlers.click?.(); },
    };
  }
  const ids = "pill daily weekly heading summary tasks claim-all status complete reset fail".split(" ");
  const elements = Object.fromEntries(ids.map(id => [id, element()]));
  const timers = [];
  const document = { getElementById: id => elements[id], createElement: element };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "daily-practice-ui.js"), "utf8"), {
    document, DailyPractice: model, setTimeout: fn => timers.push(fn),
  });
  return { elements, timers };
}
test("switching periods updates scope and preserves card nodes", () => {
  const { elements: e } = setup();
  const first = e.tasks.children[0];
  assert.match(e.pill.textContent, /2 daily rewards ready.*4 weekly rewards ready/);
  e.weekly.click();
  assert.equal(e.tasks.children[0], first);
  assert.equal(e.weekly.attributes["aria-pressed"], "true");
  assert.equal(e["claim-all"].textContent, "Claim all weekly rewards");
});
test("pending requests cannot duplicate and reset rejects stale responses", () => {
  const { elements: e, timers } = setup();
  e["claim-all"].click();
  e["claim-all"].click();
  assert.equal(timers.length, 1);
  e.reset.click();
  timers.shift()();
  assert.equal(e.status.textContent, "Period reset");
  assert.match(e.summary.textContent, /0\/3 completed/);
});
test("failed claims preserve available rewards for retry", () => {
  const { elements: e, timers } = setup();
  e.fail.checked = true;
  e["claim-all"].click();
  timers.shift()();
  assert.match(e.status.textContent, /failed/);
  assert.match(e.summary.textContent, /2 rewards ready/);
  e["claim-all"].click();
  timers.shift()();
  assert.match(e.status.textContent, /Claimed 2 daily rewards/);
});
