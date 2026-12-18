const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const model = require("./fishing-pad.js");

function setup() {
  class Element {
    constructor(tagName = "DIV") {
      this.tagName = tagName;
      this.children = [];
      this.listeners = {};
      this.value = "";
      this.textContent = "";
    }
    append(...items) { this.children.push(...items); }
    replaceChildren(...items) { this.children = items; }
    addEventListener(name, handler) { this.listeners[name] = handler; }
    querySelectorAll() { return []; }
  }
  const elements = new Map(), handlers = {};
  let frame, devices = [];
  function get(id) {
    if (!elements.has(id)) elements.set(id, new Element());
    return elements.get(id);
  }
  const document = { getElementById: get, createElement: tag => new Element(tag.toUpperCase()) };
  const window = { addEventListener(name, handler) { handlers[name] = handler; } };
  vm.runInNewContext(fs.readFileSync(require.resolve("./fishing-pad-ui.js"), "utf8"), {
    FishingPad: model, document, window, navigator: { getGamepads: () => devices },
    requestAnimationFrame(fn) { frame = fn; },
  });
  function key(key, type = "keydown") {
    handlers[type]({ key, target: new Element(), preventDefault() {} });
  }
  return { get, key, tick: () => frame(), devices: value => { devices = value; } };
}

test("keyboard input renders book, focus and return", () => {
  const ui = setup();
  ui.key("y");
  assert.equal(ui.get("pad-screen").children[0].textContent, "Fish book");
  ui.key("y", "keyup");
  ui.key("ArrowDown");
  ui.key("ArrowDown", "keyup");
  ui.key("Enter");
  assert.equal(ui.get("pad-screen").children[0].textContent, "Sardine");
  ui.key("Enter", "keyup");
  ui.key("Escape");
  assert.equal(ui.get("pad-screen").children[0].textContent, "Fish book");
});

test("gamepad polling establishes a held-button baseline and handles disconnect", () => {
  const ui = setup();
  ui.get("source").value = "gamepad";
  ui.get("source").listeners.change();
  const buttons = Array.from({ length: 16 }, () => ({ pressed: false }));
  buttons[0].pressed = true;
  ui.devices([{ mapping: "standard", buttons }]);
  ui.tick();
  assert.equal(ui.get("pad-screen").children[0].textContent, "Fishing · idle");
  buttons[0].pressed = false;
  ui.tick();
  buttons[0].pressed = true;
  ui.tick();
  assert.equal(ui.get("pad-screen").children[0].textContent, "Fishing · soaking");
  ui.devices([]);
  ui.tick();
  assert.match(ui.get("connection").textContent, /Waiting/);
});
