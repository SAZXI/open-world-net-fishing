// DOM double tests adapter behavior without claiming browser layout coverage.
const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const model = require("./localization-model.js");

function setup() {
  const ids = ["locale", "quantity", "preview", "preview-title", "quantity-label", "selection", "sale-value", "review", "plural-category",
    "measurement-input", "precision", "measurement-value", "measurement-detail"];
  const elements = Object.fromEntries(ids.map(id => [id, {
    value: "", textContent: "", handlers: {},
    addEventListener(type, handler) { this.handlers[type] = handler; },
    change() { this.handlers.change(); },
  }]));
  elements.locale.value = "en";
  elements.quantity.value = "0";
  elements["measurement-input"].value = "1.04";
  elements.precision.value = "0";
  elements.quantity.options = Array.from({ length: 6 }, (_, i) => ({ value: String(i), textContent: String(i) }));
  const document = { getElementById(id) { assert.ok(elements[id]); return elements[id]; } };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "localization-ui.js"), "utf8"), {
    document, LocalizationModel: model, Intl,
  });
  return elements;
}
test("language change updates preview semantics and preserves quantity", () => {
  const e = setup();
  e.quantity.value = "2";
  e.quantity.change();
  e.locale.value = "ar";
  e.locale.change();
  assert.equal(e.preview.lang, "ar");
  assert.equal(e.preview.dir, "rtl");
  assert.equal(e.quantity.value, "2");
  assert.equal(e.selection.textContent, model.formatPreview("ar", 2).selection);
  assert.equal(e.quantity.options[2].textContent, new Intl.NumberFormat("ar").format(2));
});
test("switching back restores LTR and subsequent quantity updates", () => {
  const e = setup();
  e.locale.value = "ar";
  e.locale.change();
  e.locale.value = "de";
  e.locale.change();
  e.quantity.value = "5";
  e.quantity.change();
  assert.equal(e.preview.dir, "ltr");
  assert.equal(e.preview.lang, "de");
  assert.equal(e["sale-value"].textContent, "Verkaufswert: 6.170 Münzen");
});

test("large quantities update the category and formatted value", () => {
  const e = setup();
  e.locale.value = "ar";
  e.quantity.value = "11";
  e.quantity.change();
  assert.equal(e["plural-category"].textContent, "Plural category: many");
  assert.equal(e.selection.textContent, model.formatPreview("ar", 11).selection);
});

test("measurement precision updates the localized unit and explains the category", () => {
  const e = setup();
  assert.equal(e["measurement-value"].textContent, "1 kilogram");
  e.precision.value = "1";
  e.precision.change();
  assert.equal(e["measurement-value"].textContent, "1.0 kilograms");
  assert.match(e["measurement-detail"].textContent, /Displayed precision category: other/);
  e["measurement-input"].value = "";
  e["measurement-input"].change();
  assert.match(e["measurement-value"].textContent, /Enter a weight/);
});
