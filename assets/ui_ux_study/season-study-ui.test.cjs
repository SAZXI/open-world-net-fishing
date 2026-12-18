const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const SeasonStudy = require("./season-study.js");

test("adapter exposes recovery and recap controls in the relevant states", () => {
  const elements = new Map();
  const document = { getElementById(id) {
    if (!elements.has(id)) elements.set(id, { handlers: {}, addEventListener(type, fn) { this.handlers[type] = fn; } });
    return elements.get(id);
  } };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "season-study-ui.js"), "utf8"), { document, SeasonStudy });
  const el = id => document.getElementById(id);
  const click = id => el(id).handlers.click();
  assert.equal(el("rank-details").hidden, true);
  click("load-fail");
  assert.equal(el("retry").hidden, false);
  click("retry");
  el("scenario").value = "platinum";
  click("restart");
  click("load-ok");
  assert.equal(el("division").textContent, "Platinum 1");
  assert.equal(el("recap").hidden, false);
  assert.match(el("recap-details").textContent, /Diamond 1/);
  click("ack");
  click("ack-fail");
  assert.match(el("ack-status").textContent, /failed/);
  click("ack");
  click("ack-ok");
  assert.match(el("ack-status").textContent, /acknowledged/);
  click("board-fail");
  assert.match(el("board-status").textContent, /unavailable/);
  click("board-empty");
  assert.match(el("board-status").textContent, /No ranked catches/);
});
