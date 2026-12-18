const { test } = require("node:test");
const assert = require("node:assert/strict");
const { settings, init } = require("./type-study.js");

test("settings map to supported typography roles", () => {
  assert.deepEqual(settings("serif", "20", "45", "1.6"), {
    font: "Georgia, serif", size: 20, width: 45, leading: 1.6,
  });
  assert.throws(() => settings("unknown", 18, 60, 1.5), RangeError);
  assert.throws(() => settings("sans", 40, 60, 1.5), RangeError);
  assert.throws(() => settings("sans", 18, 60, NaN), RangeError);
});

test("controls update the sample and reset their values", () => {
  const ids = ["type-face", "type-size", "type-width", "type-leading", "adjustable-copy",
    "size-value", "width-value", "leading-value", "sample-settings", "type-reset"];
  const elements = Object.fromEntries(ids.map(id => [id, {
    value: "", textContent: "", handlers: {}, attributes: {},
    style: { values: {}, setProperty(k, v) { this.values[k] = v; } },
    setAttribute(k, v) { this.attributes[k] = v; },
    addEventListener(type, fn) { this.handlers[type] = fn; },
  }]));
  ["sans", "18", "60", "1.5"].forEach((v, i) => { elements[ids[i]].value = v; });
  init({ getElementById: id => elements[id] });
  elements["type-face"].value = "mono";
  elements["type-size"].value = "26";
  elements["type-size"].handlers.input();
  assert.equal(elements["adjustable-copy"].style.values["--sample-size"], "26px");
  assert.equal(elements["type-size"].attributes["aria-valuetext"], "26 pixels");
  elements["type-reset"].handlers.click();
  assert.equal(elements["adjustable-copy"].style.values["--sample-size"], "18px");
  assert.equal(elements["type-face"].value, "sans");
});
