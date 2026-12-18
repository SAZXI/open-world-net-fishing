// Check application writes through a DOM double. Speech is outside this test.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const AnnouncementStudy = require("./announcement-study.js");
function setup() {
  class Element {
    constructor() { this.children = []; this.handlers = {}; this.writes = 0; this.text = ""; }
    set textContent(value) { this.text = value; this.writes++; }
    get textContent() { return this.text; }
    addEventListener(type, handler) { this.handlers[type] = handler; }
    fire(type) { this.handlers[type](); }
    replaceChildren(...children) { this.children = children; }
  }
  const elements = Object.fromEntries(
    ["mode", "start", "advance", "urgent", "reset", "progress", "status", "alert", "log"].map(id => [id, new Element()])
  );
  elements.mode.value = "grouped";
  const document = { getElementById: id => elements[id], createElement: () => new Element() };
  const script = fs.readFileSync(path.join(__dirname, "announcement-study-ui.js"), "utf8");
  vm.runInNewContext(script, { document, AnnouncementStudy });
  return elements;
}
test("grouped updates leave the status region unchanged between milestones", () => {
  const e = setup();
  e.start.fire("click");
  const writes = e.status.writes;
  e.advance.fire("click");
  assert.equal(e.status.writes, writes);
  assert.equal(e.progress.value, 25);
  e.advance.fire("click");
  assert.equal(e.status.textContent, "Catch report 50% complete.");
  assert.equal(e.log.children.length, 2);
});
test("interruption uses the alert region and reset clears it", () => {
  const e = setup();
  e.start.fire("click");
  e.urgent.fire("click");
  assert.equal(e.status.textContent, "");
  assert.match(e.alert.textContent, /Connection lost/);
  e.reset.fire("click");
  assert.equal(e.alert.textContent, "");
  assert.equal(e.log.children.length, 0);
});
