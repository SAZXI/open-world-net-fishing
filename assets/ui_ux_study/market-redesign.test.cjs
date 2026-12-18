const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const MarketModel = require("./market-model.js");

class Element {
  constructor(tag = "") {
    this.tag = tag;
    this.children = [];
    this.handlers = {};
    this.checked = false;
    this.textContent = "";
  }
  addEventListener(type, fn) { this.handlers[type] = fn; }
  dispatch(type) { this.handlers[type]?.(); }
  append(...nodes) { this.children.push(...nodes); }
  replaceChildren(...nodes) { this.children = nodes; }
  querySelectorAll() { return this.children.flatMap(row => row.children.filter(node => node.tag === "input")); }
  focus() { this.owner.activeElement = this; }
  showModal() { this.open = true; }
}
function setup() {
  const ids = ["redesign-list", "balance", "bag-count", "selection-total", "redesign-empty",
    "sell-selected", "sell-all", "redesign-status", "reject-sale", "confirm-description",
    "confirm-all", "close-market", "open-market", "market-panel", "reset-study"];
  const document = { activeElement: null };
  const make = tag => Object.assign(new Element(tag), { owner: document });
  const elements = Object.fromEntries(ids.map(id => [id, make(id)]));
  document.getElementById = id => elements[id];
  document.createElement = make;
  const timers = new Map();
  let sequence = 0;
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "market-redesign.js"), "utf8"), {
    MarketModel,
    document,
    setTimeout(fn) { timers.set(++sequence, fn); return sequence; },
    clearTimeout(id) { timers.delete(id); },
  });
  const finish = () => {
    const [id, fn] = timers.entries().next().value;
    timers.delete(id);
    fn();
  };
  return { e: elements, finish, timers, document };
}
test("rejected sale preserves selection and permits retry", () => {
  const { e, finish } = setup();
  const input = e["redesign-list"].querySelectorAll()[0];
  input.checked = true;
  input.dispatch("change");
  e["reject-sale"].checked = true;
  e["sell-selected"].dispatch("click");
  assert.equal(e["sell-selected"].disabled, true);
  finish();
  assert.match(e["redesign-status"].textContent, /failed/);
  assert.equal(e["redesign-list"].querySelectorAll()[0].checked, true);
  e["reject-sale"].checked = false;
  e["sell-selected"].dispatch("click");
  finish();
  assert.equal(e.balance.textContent, "Coins 620");
});
test("sell all requires confirmation and reset cancels pending simulation", () => {
  const { e, finish, timers } = setup();
  e["sell-all"].dispatch("click");
  assert.equal(e["confirm-all"].open, true);
  e["confirm-all"].returnValue = "cancel";
  e["confirm-all"].dispatch("close");
  assert.equal(timers.size, 0);
  e["sell-all"].dispatch("click");
  e["confirm-all"].returnValue = "confirm";
  e["confirm-all"].dispatch("close");
  e["close-market"].dispatch("click");
  finish();
  assert.equal(e["market-panel"].hidden, true);
  assert.equal(e.balance.textContent, "Coins 1,900");
  e["reset-study"].dispatch("click");
  assert.equal(e.balance.textContent, "Coins 500");
});

test("sale completion restores focus to a surviving row", () => {
  const { e, finish, document } = setup();
  const input = e["redesign-list"].querySelectorAll()[1];
  input.checked = true;
  input.dispatch("change");
  e["sell-selected"].dispatch("click");
  assert.equal(document.activeElement, e["redesign-status"]);
  finish();
  assert.equal(document.activeElement.value, "ray");
  assert.ok(e["redesign-list"].querySelectorAll().includes(document.activeElement));
});

test("selecting a fish keeps the same control in the list", () => {
  const { e } = setup();
  const input = e["redesign-list"].querySelectorAll()[0];
  input.focus();
  input.checked = true;
  input.dispatch("change");
  assert.equal(e["redesign-list"].querySelectorAll()[0], input);
  assert.match(e["selection-total"].textContent, /1 selected/);
});

test("selection summary is a status and unchanged text is not rewritten", () => {
  const html = fs.readFileSync(path.join(__dirname, "market-redesign.html"), "utf8");
  assert.match(html, /id="selection-total"[^>]*role="status"[^>]*aria-atomic="true"/);
  const { e } = setup();
  const summary = e["selection-total"];
  let value = summary.textContent;
  let writes = 0;
  Object.defineProperty(summary, "textContent", {
    get() { return value; },
    set(next) { value = next; writes++; },
  });
  const input = e["redesign-list"].querySelectorAll()[0];
  input.checked = true;
  input.dispatch("change");
  input.dispatch("change");
  assert.equal(writes, 1);
  assert.match(value, /1 selected · 120 coins/);
});

test("rejection restores the retained selection without stealing moved focus", () => {
  const { e, finish, document } = setup();
  const input = e["redesign-list"].querySelectorAll()[0];
  input.checked = true;
  input.dispatch("change");
  e["reject-sale"].checked = true;
  e["sell-selected"].dispatch("click");
  finish();
  assert.equal(document.activeElement.value, "minnow");
  e["sell-selected"].dispatch("click");
  e["close-market"].dispatch("click");
  finish();
  assert.equal(document.activeElement, e["open-market"]);
});

test("rejected sell-all does not turn the prior selection into all fish", () => {
  const { e, finish } = setup();
  const first = e["redesign-list"].querySelectorAll()[0];
  first.checked = true;
  first.dispatch("change");
  e["reject-sale"].checked = true;
  e["sell-all"].dispatch("click");
  e["confirm-all"].returnValue = "confirm";
  e["confirm-all"].dispatch("close");
  finish();
  assert.equal(e.balance.textContent, "Coins 500");
  assert.deepEqual(e["redesign-list"].querySelectorAll().map(input => input.checked), [true, false, false]);
  e["reject-sale"].checked = false;
  e["sell-selected"].dispatch("click");
  finish();
  assert.equal(e.balance.textContent, "Coins 620");
  assert.equal(e["redesign-list"].querySelectorAll().length, 2);
});
