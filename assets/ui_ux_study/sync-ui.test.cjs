const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const SyncStudy = require("./sync-model.js");

function setup() {
  const elements = {};
  let focused;
  function element(id) {
    return elements[id] = {
      id, value: "", textContent: "", attributes: {}, handlers: {},
      setAttribute(k, v) { this.attributes[k] = v; },
      getAttribute(k) { return this.attributes[k] ?? null; },
      removeAttribute(k) { delete this.attributes[k]; },
      addEventListener(k, fn) { this.handlers[k] = fn; },
      focus() { focused = id; },
      replaceChildren() {},
      querySelector() { return this.button ??= {}; },
    };
  }
  for (const id of ["version", "status", "sync", "resolve-form", "conflicts", "reset"]) element(id);
  for (const side of ["local", "remote"]) {
    const form = element(side + "-form");
    form.elements = {};
    for (const key of ["title", "notes"]) {
      form.elements[key] = element(side + "-" + key);
      element(side + "-" + key + "-error");
    }
  }
  const document = { getElementById: id => elements[id] };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "sync-ui.js"), "utf8"), { document, SyncStudy });
  return { elements, focused: () => focused };
}

test("invalid submission focuses the field and retains the other entry", () => {
  const { elements: e, focused } = setup();
  e["local-title"].value = " ";
  e["local-notes"].value = "Keep these notes";
  const form = e["local-form"];
  form.handlers.input();
  form.handlers.submit({ preventDefault() {} });
  assert.equal(focused(), "local-title");
  assert.equal(e["local-title"].getAttribute("aria-invalid"), "true");
  assert.equal(e["local-title-error"].textContent, "Enter a title.");
  assert.equal(e["local-notes"].value, "Keep these notes");
  e["local-title"].value = "Pier";
  form.handlers.input();
  assert.equal(e["local-title"].getAttribute("aria-invalid"), null);
  form.handlers.submit({ preventDefault() {} });
  assert.equal(e.status.textContent, "Draft saved on this device.");
});

test("each field has a programmatic error association", () => {
  const html = fs.readFileSync(path.join(__dirname, "sync.html"), "utf8");
  for (const side of ["local", "remote"]) for (const field of ["title", "notes"]) {
    const id = side + "-" + field;
    assert.ok(html.includes(`aria-describedby="field-hint ${id}-error"`));
    assert.ok(html.includes(`id="${id}-error"`));
  }
});
