const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const EthicsModel = require("./ethics-model.js");

class Element {
  constructor(tag) {
    this.tag = tag;
    this.children = [];
    this.handlers = {};
    this.textContent = "";
  }
  addEventListener(type, fn) { this.handlers[type] = fn; }
  append(...children) { this.children.push(...children); }
  replaceChildren(...children) { this.children = children; }
  focus() { this.focused = true; }
  querySelectorAll(tag) {
    return this.children.flatMap(child => [
      ...(child.tag === tag ? [child] : []),
      ...(child.querySelectorAll ? child.querySelectorAll(tag) : []),
    ]);
  }
  querySelector() { return this.querySelectorAll("input").find(input => input.checked); }
}
test("quiz gives feedback, scores once and restarts", () => {
  const ids = ["quiz", "question", "answers", "feedback", "next", "check"];
  const e = Object.fromEntries(ids.map(id => [id, new Element(id)]));
  const document = {
    getElementById(id) { assert.ok(e[id]); return e[id]; },
    createElement(tag) { return new Element(tag); },
    createTextNode(text) { return { textContent: text }; },
  };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "ethics-ui.js"), "utf8"), { document, EthicsModel });
  const submit = () => e.quiz.handlers.submit({ preventDefault() {} });
  for (const item of EthicsModel.questions) {
    const inputs = e.answers.querySelectorAll("input");
    inputs[item.correct].checked = true;
    submit();
    submit();
    assert.match(e.feedback.textContent, /^Correct/);
    assert.ok(inputs.every(input => input.disabled));
    e.next.handlers.click();
  }
  assert.equal(e.quiz.hidden, true);
  assert.match(e.question.textContent, /6 of 6 correct/);
  e.next.handlers.click();
  assert.equal(e.quiz.hidden, false);
  assert.match(e.question.textContent, /^1 of 6/);
  assert.equal(e.next.hidden, true);
});
