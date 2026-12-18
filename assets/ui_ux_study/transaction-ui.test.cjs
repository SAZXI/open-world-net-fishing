const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const TransactionModel = require("./transaction-model.js");

function setup() {
  const ids = ["selection", "begin-sale", "deliver-sale", "check-sale", "retry-sale",
    "reset-sale", "continue-sale", "late-sale", "simulation-status", "delivery", "transaction-status", "server-view"];
  const elements = Object.fromEntries(ids.map(id => [id, {
    handlers: {}, value: "", hidden: false,
    addEventListener(type, handler) { this.handlers[type] = handler; },
    click() { this.handlers.click(); },
    focus() { this.focused = true; },
  }]));
  const inputs = [{ value: "minnow", checked: true }, { value: "ray", checked: false }];
  elements.selection.querySelectorAll = selector =>
    selector === "input:checked" ? inputs.filter(input => input.checked) : inputs;
  elements.delivery.value = "response_lost";
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "transaction-ui.js"), "utf8"), {
    TransactionModel, document: { getElementById: id => elements[id] },
  });
  return { elements, inputs };
}

test("lost response exposes recovery controls and retry confirms once", () => {
  const { elements: e } = setup();
  e["begin-sale"].click();
  assert.equal(e.selection.disabled, true);
  e["deliver-sale"].click();
  assert.equal(e["check-sale"].hidden, false);
  assert.match(e["transaction-status"].textContent, /couldn’t confirm/);
  e["retry-sale"].click();
  e["deliver-sale"].click();
  assert.match(e["transaction-status"].textContent, /confirmed.*120 coins/);
  assert.match(e["server-view"].textContent, /Coins: 620.*Receipts: 1/);
});

test("status check and reset restore the expected controls", () => {
  const { elements: e, inputs } = setup();
  e.delivery.value = "request_lost";
  e["begin-sale"].click();
  e["deliver-sale"].click();
  e["check-sale"].click();
  assert.match(e["transaction-status"].textContent, /No sale was found/);
  assert.equal(e["retry-sale"].hidden, false);
  e["reset-sale"].click();
  assert.equal(e.selection.disabled, false);
  assert.equal(inputs.some(input => input.checked), false);
  assert.match(e["server-view"].textContent, /Coins: 500/);
});

test("rejection preserves selection and a confirmed sale removes sold choices", () => {
  const { elements: e, inputs } = setup();
  e.delivery.value = "too_far";
  e["begin-sale"].click();
  e["deliver-sale"].click();
  assert.match(e["transaction-status"].textContent, /Move closer/);
  assert.equal(inputs[0].checked, true);
  assert.equal(e["continue-sale"].hidden, false);
  e["continue-sale"].click();
  assert.equal(e.selection.disabled, false);
  assert.equal(inputs[0].checked, true);
  e.delivery.value = "success";
  e["begin-sale"].click();
  e["deliver-sale"].click();
  assert.equal(inputs[0].checked, false);
  assert.equal(inputs[0].disabled, true);
  assert.equal(inputs[1].disabled, false);
  e["continue-sale"].click();
  inputs[1].checked = true;
  e["begin-sale"].click();
  e["deliver-sale"].click();
  assert.match(e["server-view"].textContent, /Coins: 1540.*Receipts: 2/);
});

test("a lost response does not reveal or clear the submitted selection before reconciliation", () => {
  const { elements: e, inputs } = setup();
  e["begin-sale"].click();
  e["deliver-sale"].click();
  assert.equal(inputs[0].checked, true);
  assert.equal(inputs[0].disabled, false);
  e["check-sale"].click();
  assert.equal(inputs[0].checked, false);
  assert.equal(inputs[0].disabled, true);
});

test("a delayed request can be processed after a status check and retried once", () => {
  const { elements: e } = setup();
  e.delivery.value = "request_delayed";
  e["begin-sale"].click();
  e["deliver-sale"].click();
  e["check-sale"].click();
  assert.match(e["transaction-status"].textContent, /may still arrive/);
  assert.equal(e["late-sale"].hidden, false);
  e["late-sale"].click();
  assert.equal(e["late-sale"].hidden, true);
  e["retry-sale"].click();
  e["deliver-sale"].click();
  assert.match(e["server-view"].textContent, /Coins: 620.*Receipts: 1/);
});
