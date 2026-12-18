const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const FormFeedback = require("./form-feedback.js");
class Element {
  constructor(id) { this.id = id; this.value = ""; this.handlers = {}; this.attrs = {}; this.children = []; }
  addEventListener(type, fn) { this.handlers[type] = fn; }
  setAttribute(key, value) { this.attrs[key] = value; }
  append(child) { this.children.push(child); }
  replaceChildren() { this.children = []; }
  focus() { this.focused = true; }
}
test("summary links to invalid fields and clears after correction", () => {
  const ids = ["waypoint-name", "waypoint-distance", "waypoint-errors", "waypoint-error-list", "waypoint-status", "waypoint-name-error", "waypoint-distance-error", "waypoint-form"];
  const elements = Object.fromEntries(ids.map(id => [id, new Element(id)]));
  const document = { getElementById(id) { return elements[id]; }, createElement(tag) { return new Element(tag); } };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "form-feedback-ui.js"), "utf8"), { document, FormFeedback });
  const submit = () => elements["waypoint-form"].handlers.submit({ preventDefault() {} });
  submit();
  assert.equal(elements["waypoint-errors"].focused, true);
  assert.equal(elements["waypoint-error-list"].children.length, 2);
  const link = elements["waypoint-error-list"].children[0].children[0];
  assert.equal(link.href, "#waypoint-name");
  link.handlers.click({ preventDefault() {} });
  assert.equal(elements["waypoint-name"].focused, true);
  elements["waypoint-name"].value = "Pier";
  elements["waypoint-distance"].value = "20";
  elements["waypoint-distance"].handlers.input();
  assert.equal(elements["waypoint-errors"].hidden, true);
  submit();
  assert.match(elements["waypoint-status"].textContent, /saved/);
});
