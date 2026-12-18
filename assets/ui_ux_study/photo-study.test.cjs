const test = require("node:test");
const assert = require("node:assert/strict");
const model = require("./photo-study.js");
const init = require("./photo-study-ui.js");

test("preferred-input changes update proposed hints and preserve the source's entry-time hints", () => {
  let state = model.transition(model.initial(), { type: "input", value: "keyboard" });
  state = model.transition(state, { type: "enter" });
  assert.deepEqual(model.labels(state), { enter: "Photo [P]", hide: "Hide Bar [H]", exit: "Exit [P]" });
  state = model.transition(state, { type: "input", value: "touch" });
  assert.deepEqual(model.labels(state), { enter: "Photo", hide: "Hide Bar", exit: "Exit" });
  state = model.transition(state, { type: "layout", value: "source" });
  assert.deepEqual(model.labels(state), { enter: "Photo", hide: "Hide Bar [H]", exit: "Exit" });
  state = model.transition(state, { type: "input", value: "gamepad" });
  assert.equal(model.labels(state).hide, "Hide Bar [H]");
  state = model.transition(state, { type: "exit" });
  state = model.transition(state, { type: "enter" });
  assert.equal(model.labels(state).hide, "Hide Bar");
});

test("unsupported input modes do not change the study", () => {
  const state = model.initial();
  assert.equal(model.transition(state, { type: "input", value: "unknown" }), state);
});

test("hidden controls must be restored before adjusting the view", () => {
  const active = model.transition(model.initial(), { type: "enter" });
  const changed = model.transition(active, { type: "step", value: -5 });
  const hidden = model.transition(changed, { type: "hide" });
  assert.equal(model.transition(hidden, { type: "step", value: -5 }), hidden);
  const restored = model.transition(hidden, { type: "restore" });
  assert.equal(restored.hidden, false);
  assert.equal(model.transition(restored, { type: "resetFov" }).fov, 70);
  const exited = model.transition(hidden, { type: "exit" });
  assert.equal(exited.active, false);
  assert.equal(exited.hidden, false);
  assert.equal(exited.fov, 70);
});

test("field of view is bounded and zoom decreases as it widens", () => {
  let state = model.transition(model.initial(), { type: "enter" });
  for (let i = 0; i < 20; i++) state = model.transition(state, { type: "step", value: -5 });
  assert.equal(state.fov, 50);
  for (let i = 0; i < 20; i++) state = model.transition(state, { type: "step", value: 5 });
  assert.equal(state.fov, 85);
  assert.ok(model.zoom(50) > model.zoom(70) && model.zoom(70) > model.zoom(85));
  assert.throws(() => model.zoom(NaN), RangeError);
});

test("adapter moves focus to recovery and back to the entry control", () => {
  let focused;
  const elements = new Map();
  const get = id => {
    if (!elements.has(id)) elements.set(id, {
      style: {}, dataset: {}, handlers: {},
      addEventListener(type, fn) { this.handlers[type] = fn; },
      focus() { focused = id; },
    });
    return elements.get(id);
  };
  const doc = { getElementById: get, addEventListener() {} };
  init(model, doc);
  const click = id => get(id).handlers.click();
  click("enter");
  assert.equal(focused, "minus");
  click("hide");
  assert.equal(get("toolbar").hidden, true);
  assert.equal(get("restore").hidden, false);
  assert.equal(focused, "restore");
  click("restore");
  assert.equal(focused, "hide");
  click("exit");
  assert.equal(focused, "enter");
});
