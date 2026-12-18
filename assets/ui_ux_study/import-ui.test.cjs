const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const ImportModel = require("./import-model.js");
function setup() {
  function element() {
    return { hidden: false, value: "", textContent: "", children: [], handlers: {},
      addEventListener(k, f) { this.handlers[k] = f; },
      replaceChildren(...nodes) { this.children = nodes; },
      append(...nodes) { this.children.push(...nodes); },
      focus() { this.focused = true; },
      setSelectionRange(start, end) { this.selection = [start, end]; },
      querySelector() { return this.heading ||= element(); },
      click() { this.handlers.click?.(); } };
  }
  const ids = "edit-screen review-screen done-screen import-status inventory-view review-summary import-errors preview-rows commit-import result-title result-summary undo-import new-import inspect csv mapping map-code map-name map-quantity review-import edit-import change-inventory reset-import".split(" ");
  const e = Object.fromEntries(ids.map(id => [id, element()]));
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "import-ui.js"), "utf8"), {
    ImportModel, document: { getElementById: id => e[id], createElement: element },
  });
  return e;
}
test("mapping, review, stale revision and recovery remain explicit", () => {
  const e = setup();
  e.csv.value = "Code,Name,Quantity\nA,Box,2";
  e.inspect.click();
  assert.equal(e.mapping.hidden, false);
  e["map-code"].value = "0";
  e["map-name"].value = "1";
  e["map-quantity"].value = "2";
  e["review-import"].click();
  assert.equal(e["review-screen"].hidden, false);
  assert.equal(e["preview-rows"].children.length, 1);
  e["change-inventory"].click();
  e["commit-import"].click();
  assert.equal(e["edit-screen"].hidden, false);
  assert.match(e["import-status"].textContent, /Review again|Review the import again/);
  e["review-import"].click();
  e["commit-import"].click();
  assert.match(e["result-summary"].textContent, /1 records added/);
  e["undo-import"].click();
  assert.equal(e["result-title"].textContent, "Import undone");
  e["new-import"].click();
  assert.equal(e["edit-screen"].hidden, false);
});
test("editing CSV invalidates the displayed column mapping", () => {
  const e = setup();
  e.csv.value = "Code,Name,Quantity\nA,Box,2";
  e.inspect.click();
  e.csv.handlers.input();
  assert.equal(e.mapping.hidden, true);
  assert.equal(e["import-status"].textContent, "");
});
test("error navigation selects the source record and preserves unchanged headers", () => {
  const e = setup();
  e.csv.value = 'Code,Name,Quantity\nA,"Box\nlarge",0\nB,Other,-1';
  e.inspect.click();
  e["map-code"].value = "0";
  e["map-name"].value = "1";
  e["map-quantity"].value = "2";
  e["review-import"].click();
  const error = e["import-errors"].children[0];
  error.children[1].click();
  assert.equal(e["edit-screen"].hidden, false);
  assert.equal(e.csv.value.slice(...e.csv.selection), "B,Other,-1");
  e.csv.value = e.csv.value.replace("-1", "1");
  e.csv.handlers.input();
  e.inspect.click();
  assert.equal(e["map-quantity"].value, "2");
  e.csv.value = "Name,Code,Quantity\nBox,A,1";
  e.csv.handlers.input();
  e.inspect.click();
  assert.equal(e["map-quantity"].value, "");
});
