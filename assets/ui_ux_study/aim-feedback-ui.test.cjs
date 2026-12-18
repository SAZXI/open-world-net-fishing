const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const model = require("./aim-feedback.js");

test("scene records the evaluated target separately from the moving ring", () => {
  let frame;
  const listeners = {}, elements = {
    snap: { checked: true }, "show-target": { checked: true },
    "aim-status": {}, "aim-click": {}, reset: { addEventListener() {} },
    "aim-scene": {
      getContext: () => ({ beginPath() {}, arc() {}, fill() {}, stroke() {}, fillRect() {}, fillText() {} }),
      getBoundingClientRect: () => ({ left: 0, top: 0, width: 800, height: 480 }),
      addEventListener(name, fn) { listeners[name] = fn; },
    },
  };
  vm.runInNewContext(fs.readFileSync(require.resolve("./aim-feedback-ui.js"), "utf8"), {
    AimFeedback: model, document: { getElementById: id => elements[id] },
    requestAnimationFrame(fn) { frame = fn; },
  });
  listeners.pointermove({ clientX: 100, clientY: 100 });
  frame(0);
  listeners.pointermove({ clientX: 440, clientY: 160 });
  frame(16);
  listeners.pointerdown({ clientX: 440, clientY: 160 });
  assert.match(elements["aim-click"].textContent, /snapped target \(22.0, 8.0\)/);
  assert.doesNotMatch(elements["aim-click"].textContent, /visible ring \(22.0, 8.0\)/);
  listeners.pointermove({ clientX: 200, clientY: 400 });
  frame(32);
  assert.match(elements["aim-status"].textContent, /invalid/);
  listeners.pointerleave();
  assert.match(elements["aim-status"].textContent, /Move over/);
});
