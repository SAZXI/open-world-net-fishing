// Adapter checks using a DOM double. Rendering requires a real browser.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const ColorModel = require("./color-model.js");
const CvdModel = require("./cvd-model.js");

function setup() {
  class Element {
    constructor() { this.children = []; this.style = {}; this.attributes = {}; }
    append(...children) { this.children.push(...children); }
    replaceChildren(...children) { this.children = children; }
    setAttribute(name, value) { this.attributes[name] = value; }
    addEventListener(name, handler) { this[name] = handler; }
  }
  const elements = Object.fromEntries(["cvd-type", "cvd-colors", "cvd-labels"].map(id => [id, new Element()]));
  elements["cvd-type"].value = "original";
  const document = {
    getElementById: id => elements[id],
    createElement: () => new Element(),
    createTextNode: text => ({ text }),
  };
  const script = fs.readFileSync(path.join(__dirname, "cvd-study-ui.js"), "utf8");
  vm.runInNewContext(script, { document, ColorModel, CvdModel });
  return elements;
}

test("status labels and distinct shapes remain when the simulation changes", () => {
  const e = setup();
  const original = e["cvd-colors"].children[0].style.backgroundColor;
  e["cvd-type"].value = "deutan";
  e["cvd-type"].change();
  assert.notEqual(e["cvd-colors"].children[0].style.backgroundColor, original);
  const labels = e["cvd-labels"].children;
  assert.deepEqual(labels.map(item => item.children[1].text), ["Ready", "Waiting", "Failed"]);
  assert.deepEqual(labels.map(item => item.children[0].className), ["cvd-shape ready", "cvd-shape waiting", "cvd-shape failed"]);
  assert.ok(labels.every(item => item.children[0].attributes["aria-hidden"] === "true"));
  assert.ok(labels.every(item => ColorModel.contrast(item.style.color, item.style.backgroundColor) >= 4.5));
});
