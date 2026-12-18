const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const model = require("./scrim-model.js");
function setup() {
  const make = () => ({ value: "", textContent: "", style: {}, children: [], handlers: {},
    append(...nodes) { this.children.push(...nodes); },
    addEventListener(k, fn) { this.handlers[k] = fn; } });
  const ids = ["scrim-text", "scrim-color", "scrim-opacity", "scrim-threshold", "scrim-space", "scrim-scenes", "scrim-result", "scrim-suggest"];
  const e = Object.fromEntries(ids.map(id => [id, make()]));
  e["scrim-text"].value = "#ffffff";
  e["scrim-color"].value = "#000000";
  e["scrim-opacity"].value = "0";
  e["scrim-threshold"].value = "4.5";
  e["scrim-space"].value = "encoded";
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "scrim-study-ui.js"), "utf8"), {
    document: { getElementById: id => e[id], createElement: make }, ScrimModel: model,
  });
  return e;
}
test("suggestion updates the opacity and reports the passing sample result", () => {
  const e = setup();
  assert.equal(e["scrim-scenes"].children.length, 4);
  assert.match(e["scrim-result"].textContent, /Below target/);
  e["scrim-suggest"].handlers.click();
  assert.match(e["scrim-result"].textContent, /Pass/);
  assert.ok(Number(e["scrim-opacity"].value) > 0);
});
test("impossible text and panel colors explain the unavailable suggestion", () => {
  const e = setup();
  e["scrim-text"].value = "#000000";
  e["scrim-color"].value = "#000000";
  e["scrim-text"].handlers.input();
  assert.equal(e["scrim-suggest"].disabled, true);
  assert.match(e["scrim-suggest"].textContent, /No passing opacity/);
});
test("changing the blend assumption updates the predicted surface", () => {
  const e = setup();
  e["scrim-opacity"].value = "128";
  e["scrim-opacity"].handlers.input();
  const layer = e["scrim-scenes"].children[1].children[0].children[0];
  const encoded = layer.style.backgroundColor;
  e["scrim-space"].value = "linear";
  e["scrim-space"].handlers.input();
  assert.notEqual(layer.style.backgroundColor, encoded);
});
