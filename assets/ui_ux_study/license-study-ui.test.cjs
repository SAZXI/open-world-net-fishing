const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const LicenseStudy = require("./license-study-model.js");

function setup() {
  const ids = ["scene", "layout", "width", "level", "rank", "xp", "fill", "pill", "panel",
    "full-rank", "next-rank", "requirements", "coins", "confirm-description", "rebirth", "status", "confirm", "close", "cancel", "accept",
    "long", "locked", "reset"];
  const elements = Object.fromEntries(ids.map(id => [id, {
    value: "", checked: false, style: {}, attrs: {}, handlers: {}, classes: {},
    addEventListener(type, handler) { this.handlers[type] = handler; },
    setAttribute(name, value) { this.attrs[name] = value; },
    click() { if (!this.disabled) this.handlers.click?.(); },
    change() { this.handlers.change?.(); },
    focus() { this.focused = true; },
  }]));
  for (const el of Object.values(elements)) el.classList = {
    toggle(name, on) { el.classes[name] = on; }
  };
  const dialog = elements.confirm;
  dialog.showModal = () => { dialog.open = true; };
  dialog.close = () => { dialog.open = false; dialog.handlers.close(); };
  elements.layout.value = "lines";
  elements.width.value = "wide";
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "license-study-ui.js"), "utf8"), {
    LicenseStudy, document: { getElementById: id => elements[id] }
  });
  return elements;
}
test("cancel preserves progress and returns focus to review", () => {
  const e = setup();
  e.pill.click();
  assert.equal(e.panel.hidden, false);
  e.rebirth.click();
  assert.equal(e.confirm.open, true);
  assert.match(e["confirm-description"].textContent, /500 coins.*level 10/);
  e.cancel.click();
  assert.equal(e.confirm.open, false);
  assert.equal(e.rebirth.focused, true);
  assert.match(e.level.textContent, /10/);
});
test("confirmation resets progress and returns focus to close", () => {
  const e = setup();
  e.pill.click();
  e.rebirth.click();
  e.accept.click();
  assert.equal(e.rebirth.disabled, true);
  assert.equal(e.close.focused, true);
  assert.match(e.status.textContent, /complete/);
  assert.match(e["full-rank"].textContent, /Deckhand/);
  assert.match(e["next-rank"].textContent, /Lv. 10/);
  e.close.click();
  assert.equal(e.panel.hidden, true);
  assert.equal(e.pill.focused, true);
});
test("long rank, compact scene and unmet requirements are reflected", () => {
  const e = setup();
  e.long.checked = true;
  e.long.change();
  e.layout.value = "compact";
  e.layout.change();
  e.width.value = "phone";
  e.width.change();
  e.locked.checked = true;
  e.locked.change();
  assert.equal(e.scene.classes.compact, true);
  assert.equal(e.scene.classes.phone, true);
  assert.match(e["full-rank"].textContent, /International/);
  assert.match(e.pill.attrs["aria-label"], /International Fishing Apprentice/);
  assert.equal(e.rebirth.disabled, true);
});
