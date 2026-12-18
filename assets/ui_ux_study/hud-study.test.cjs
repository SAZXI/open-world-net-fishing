const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const read = file => fs.readFileSync(path.join(__dirname, file), "utf8");

test("all HUD previews show matching core fields in every state", () => {
  const tiles = Object.fromEntries(["state", "action", "capacity"].map(key => [key, [{}, {}, {}]]));
  const phase = { value: "ready", addEventListener(type, fn) { this.change = fn; } };
  const announcement = {};
  const document = {
    getElementById(id) { return id === "phase" ? phase : announcement; },
    querySelectorAll(selector) { return tiles[selector.split(".").at(-1)]; },
  };
  vm.runInNewContext(read("hud-study.js"), { document });
  assert.equal(tiles.state[0].textContent, "Ready to cast");
  phase.value = "casting";
  phase.change();
  assert.equal(tiles.action[0].textContent, "Casting…");
  phase.value = "caught";
  phase.change();
  for (const group of Object.values(tiles)) assert.ok(group.every(tile => tile.textContent === group[0].textContent));
  assert.equal(tiles.capacity[2].textContent, "Bag 5/20");
  assert.match(announcement.textContent, /Catch received/);
});
test("illustrations provide matching information and labeled state control", () => {
  const html = read("hud-study.html");
  for (const key of ["state", "range", "capacity", "action"]) {
    assert.equal((html.match(new RegExp(`class="tile ${key}"`, "g")) || []).length, 3);
  }
  assert.match(html, /for="phase"/);
  assert.match(html, /id="phase"/);
});

test("optional range breakdown leaves the core range visible", () => {
  const html = read("hud-study.html");
  const disclosure = html.match(/<div class="hud disclosure"[\s\S]*?<\/div>\s*<\/div>/)?.[0];
  assert.ok(disclosure);
  assert.match(disclosure, /class="tile range"[\s\S]*?<details/);
  assert.match(disclosure, /<summary>Range details<\/summary>/);
  assert.match(disclosure, /class="tile state"/);
  assert.match(disclosure, /class="tile action"/);
});
