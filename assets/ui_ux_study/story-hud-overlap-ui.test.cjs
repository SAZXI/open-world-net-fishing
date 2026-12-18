const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const model = require("./story-hud-overlap.js");

function setup() {
  const values = { device: "desktop", story: "dialogue", phase: "idle", context: "play" };
  const ids = "device story phase context current proposed current-info proposed-info status coverage actions source-state exclusive-state trace".split(" ");
  const elements = Object.fromEntries(ids.map(id => [id, {
    value: values[id] || "", textContent: "", innerHTML: "", handlers: {}, attributes: {},
    setAttribute(key, value) { this.attributes[key] = value; },
    addEventListener(type, handler) { this.handlers[type] = handler; },
    input(value) { this.value = value; this.handlers.input(); },
    click(action) { this.handlers.click({ target: { dataset: { action } } }); }
  }]));
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "story-hud-overlap-ui.js"), "utf8"), {
    document: { getElementById: id => elements[id] }, StoryHudOverlap: model
  });
  return elements;
}

test("viewport and menu choices update coverage and the diagram", () => {
  const e = setup();
  e.device.input("compact");
  e.context.input("dock");
  assert.match(e.status.textContent, /666 × 374/);
  assert.match(e.coverage.textContent, /Skip 100%/);
  assert.match(e["proposed-info"].textContent, /open menu/);
  assert.match(e.current.innerHTML, /#73518d/);
  e.context.input("play");
  assert.equal(e.coverage.textContent, "No open menu.");
});

test("the ownership exercise preserves and restores the proposal line", () => {
  const e = setup();
  for (const action of ["unlock", "watch", "dock", "next"]) e.actions.click(action);
  assert.match(e["source-state"].textContent, /line 2/);
  assert.match(e["exclusive-state"].textContent, /deferred · line 1/);
  e.actions.click("close");
  assert.match(e["exclusive-state"].textContent, /dialogue · line 1/);
  e.actions.click("reset");
  assert.match(e["source-state"].textContent, /none/);
});
