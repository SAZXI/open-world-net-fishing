const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const AuthStudy = require("./auth-study.js");

class Element {
  constructor(tag) { this.tag = tag; this.children = []; this.handlers = {}; this.attributes = {}; }
  append(...children) { this.children.push(...children); }
  setAttribute(key, value) { this.attributes[key] = value; }
  addEventListener(type, fn) { this.handlers[type] = fn; }
}

test("each radio group updates its own status with the selected rationale", () => {
  const container = new Element("div");
  const document = {
    getElementById(id) { assert.equal(id, "cases"); return container; },
    createElement(tag) { return new Element(tag); },
    createTextNode(textContent) { return { textContent }; },
  };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "auth-study-ui.js"), "utf8"), { document, AuthStudy });
  assert.equal(container.children.length, AuthStudy.cases.length);
  container.children.forEach((field, index) => {
    const item = AuthStudy.cases[index];
    assert.equal(field.tag, "fieldset");
    const feedback = field.children.at(-1);
    assert.equal(feedback.attributes.role, "status");
    const labels = field.children.filter(child => child.tag === "label");
    labels.forEach((label, choice) => {
      const input = label.children[0];
      assert.equal(input.type, "radio");
      assert.equal(input.name, item.id);
      input.handlers.change();
      assert.ok(feedback.textContent.startsWith(choice === item.best ? "Helpful choice." : "Review this choice."));
    });
  });
});
