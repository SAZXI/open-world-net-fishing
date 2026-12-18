const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

function setup() {
  const ids = ["label-form", "label", "label-error", "save-label", "save-status", "primary", "secondary", "sample-status"];
  const elements = Object.fromEntries(ids.map(id => [id, {
    value: "", textContent: "", handlers: {}, attributes: {}, hidden: false,
    addEventListener(type, fn) { this.handlers[type] = fn; },
    setAttribute(name, value) { this.attributes[name] = value; },
    focus() { this.focused = true; },
  }]));
  const timers = [];
  const document = { getElementById(id) { assert.ok(elements[id]); return elements[id]; } };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "components.js"), "utf8"), {
    document, Intl, FormFeedback: require("./form-feedback.js"), setTimeout(fn) { timers.push(fn); },
  });
  const submit = () => {
    let prevented = false;
    elements["label-form"].handlers.submit({ preventDefault() { prevented = true; } });
    assert.equal(prevented, true);
  };
  return { elements, timers, submit, document };
}
test("invalid labels identify the field and can be corrected", () => {
  const { elements: e, submit } = setup();
  submit();
  assert.equal(e.label.attributes["aria-invalid"], "true");
  assert.equal(e.label.focused, true);
  assert.equal(e["label-error"].hidden, false);
  e.label.value = "Silver";
  e.label.handlers.input();
  assert.equal(e["label-error"].hidden, true);
  assert.equal(e.label.attributes["aria-invalid"], "false");
});
test("saving prevents duplicate requests and restores the control", () => {
  const { elements: e, timers, submit } = setup();
  e.label.value = "Harbor";
  submit();
  submit();
  assert.equal(timers.length, 1);
  assert.equal(e.label.readOnly, true);
  assert.equal(e["save-label"].attributes["aria-disabled"], "true");
  timers.shift()();
  assert.equal(e.label.readOnly, false);
  assert.match(e["save-status"].textContent, /Harbor.*saved/);
});

test("invalid Enter submission announces feedback when focus is already in the field", () => {
  const { elements: e, document, submit } = setup();
  document.activeElement = e.label;
  e.label.value = "A";
  submit();
  assert.match(e["save-status"].textContent, /2 to 24 characters/);
  e.label.value = "Angler";
  e.label.handlers.input();
  assert.equal(e["save-status"].textContent, "");
});
test("primary and secondary specimens provide feedback", () => {
  const { elements: e } = setup();
  e.secondary.handlers.click();
  assert.match(e["sample-status"].textContent, /Secondary/);
});
