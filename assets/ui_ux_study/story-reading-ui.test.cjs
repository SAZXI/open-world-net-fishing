const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const model = require("./story-reading.js");

function setup() {
  const ids = "scene progress speaker role dialogue previous next reading confirmation result result-title layout size skip cancel confirm-skip replay skip-title".split(" ");
  const elements = Object.fromEntries(ids.map(id => [id, {
    dataset: {}, handlers: {}, textContent: "",
    addEventListener(type, handler) { this.handlers[type] = handler; },
    focus() { focused = id; },
    click() { this.handlers.click?.(); },
    change(value) { this.handlers.change?.({ target: { value } }); },
  }]));
  let focused;
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "story-reading-ui.js"), "utf8"), {
    document: { getElementById: id => elements[id] }, StoryReading: model,
  });
  return { elements, focus: () => focused };
}

test("reading settings preserve the line and focus stays on the setting", () => {
  const { elements: e, focus } = setup();
  e.next.click();
  assert.equal(focus(), "speaker");
  e.layout.change("reading");
  e.size.focus();
  e.size.change("larger");
  assert.equal(e.progress.textContent, "Line 2 of 4");
  assert.equal(e.scene.dataset.size, "larger");
  assert.equal(focus(), "size");
});

test("skip review, cancellation and replay restore logical focus", () => {
  const { elements: e, focus } = setup();
  e.skip.click();
  assert.equal(e.reading.hidden, true);
  assert.equal(focus(), "skip-title");
  e.cancel.click();
  assert.equal(focus(), "skip");
  e.skip.click(); e["confirm-skip"].click();
  assert.equal(e.result.hidden, false);
  assert.equal(focus(), "result-title");
  e.replay.click();
  assert.equal(e.progress.textContent, "Line 1 of 4");
  assert.equal(focus(), "speaker");
});

test("episode sample text matches the source configuration", () => {
  const source = fs.readFileSync(path.resolve(__dirname, "../../src/ReplicatedStorage/Shared/StoryEpisodesConfig.luau"), "utf8");
  for (const line of model.lines) assert.ok(source.includes(`text = "${line.text}"`));
});
