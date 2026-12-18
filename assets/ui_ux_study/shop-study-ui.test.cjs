const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const ShopStudy = require("./shop-study-model.js");
function setup() {
  const document = { activeElement: null };
  const ids = ["item", "balance", "name", "price", "shortfall", "ownership", "buy", "equip",
    "check", "status", "earn", "success", "reject", "lost", "cancel", "complete", "reset"];
  const elements = Object.fromEntries(ids.map(id => [id, {
    hidden: false, disabled: false, textContent: "", handlers: {},
    addEventListener(type, handler) { this.handlers[type] = handler; },
    focus() { document.activeElement = this; },
    click() { if (!this.disabled && !this.hidden) { this.focus(); this.handlers.click?.(); } },
    change() { this.handlers.change?.(); }
  }]));
  document.getElementById = id => elements[id];
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "shop-study-ui.js"), "utf8"), { ShopStudy, document });
  return { document, e: elements };
}
test("lost purchase keeps the old view and sends focus to reconciliation", () => {
  const { document, e } = setup();
  assert.equal(e.buy.disabled, true);
  assert.match(e.shortfall.textContent, /3,500/);
  e.earn.click();
  e.buy.click();
  assert.equal(document.activeElement, e.status);
  e.lost.click();
  assert.equal(document.activeElement, e.check);
  assert.match(e.balance.textContent, /13,000/);
  assert.match(e.balance.textContent, /Last confirmed/);
  assert.equal(e.ownership.textContent, "Ownership unconfirmed");
  assert.equal(e.buy.hidden, true);
  e.check.click();
  assert.match(e.balance.textContent, /500/);
  assert.equal(e.ownership.textContent, "Equipped");
  assert.equal(document.activeElement, e.status);
});
test("platform completion offers ownership check and then equip", () => {
  const { document, e } = setup();
  e.item.value = "gold";
  e.item.change();
  e.buy.click();
  e.complete.click();
  assert.equal(document.activeElement, e.check);
  e.check.click();
  assert.equal(document.activeElement, e.equip);
  e.equip.click();
  assert.equal(e.ownership.textContent, "Equipped");
});
