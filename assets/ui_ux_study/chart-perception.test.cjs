const { test } = require("node:test");
const assert = require("node:assert/strict");
const { plotSettings, score, init } = require("./chart-perception.js");

test("grid intervals include both ends at every supported height", () => {
  for (const height of [40, 80, 160, 320]) {
    for (const interval of [10, 20, 50, 100]) {
      const settings = plotSettings(String(height), String(interval));
      assert.equal(settings.height, height);
      assert.equal(settings.grid[0], 0);
      assert.equal(settings.grid.at(-1), 100);
      assert.equal(settings.grid.length, 100 / interval + 1);
    }
  }
  assert.throws(() => plotSettings(0, 20), RangeError);
  assert.throws(() => plotSettings(80, 3), RangeError);
});

test("scores absolute estimation error in chart units", () => {
  assert.deepEqual(score([35, 65], 25), { difference: 30, error: 5 });
  assert.deepEqual(score([65, 35], 35), { difference: 30, error: 5 });
  assert.throws(() => score([35, 65], -1), RangeError);
  assert.throws(() => score([35, 65], NaN), RangeError);
  assert.throws(() => score([35, 101], 20), RangeError);
});

test("controls redraw the plot and advance the practice pair", () => {
  function element(value = "") {
    return {
      value, textContent: "", attrs: {}, children: [], handlers: {},
      setAttribute(key, val) { this.attrs[key] = val; },
      replaceChildren() { this.children = []; },
      appendChild(child) { this.children.push(child); },
      addEventListener(key, fn) { this.handlers[key] = fn; },
    };
  }
  const ids = ["plot-height", "grid-interval", "perception-plot", "exact-values", "estimate-form",
    "estimate", "estimate-feedback", "next-trial"];
  const elements = Object.fromEntries(ids.map(id => [id, element()]));
  elements["plot-height"].value = "80";
  elements["grid-interval"].value = "20";
  init({ getElementById: id => elements[id], createElementNS: () => element() });
  assert.equal(elements["perception-plot"].attrs.viewBox, "0 0 320 124");
  assert.match(elements["exact-values"].textContent, /A is 35 and B is 65/);
  elements["plot-height"].value = "160";
  elements["plot-height"].handlers.change();
  assert.equal(elements["perception-plot"].attrs.viewBox, "0 0 320 204");
  elements.estimate.value = "25";
  elements["estimate-form"].handlers.submit({ preventDefault() {} });
  assert.match(elements["estimate-feedback"].textContent, /Absolute error 5 units/);
  elements["next-trial"].handlers.click();
  assert.equal(elements.estimate.value, "");
  assert.match(elements["exact-values"].textContent, /A is 45 and B is 70/);
});
