const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const model = require("./harbor-comparison.js");
const init = require("./harbor-comparison-ui.js");

test("sort totals without treating missing reports as zero", () => {
  const names = direction => model.order(model.stations, "evening", direction).map(r => r.name);
  assert.deepEqual(names("ascending"), ["West Harbor", "South Dock", "East Pier", "North Cove"]);
  assert.deepEqual(names("descending"), ["East Pier", "South Dock", "West Harbor", "North Cove"]);
  assert.equal(model.display(0), "0");
  assert.equal(model.display(null), "No report");
});

test("sort validates options and leaves original order intact", () => {
  const original = model.stations.map(r => r.name);
  model.order(model.stations, "name", "descending");
  assert.deepEqual(model.stations.map(r => r.name), original);
  assert.throws(() => model.order(model.stations, "unknown", "ascending"), RangeError);
  assert.throws(() => model.order(model.stations, "name", "up"), RangeError);
});

test("rendered data cells reference the row and both levels of column headers", () => {
  function element() {
    return {
      children: [], attrs: {}, handlers: {},
      appendChild(child) { this.children.push(child); },
      replaceChildren() { this.children = []; },
      setAttribute(key, value) { this.attrs[key] = value; },
      addEventListener(key, fn) { this.handlers[key] = fn; },
    };
  }
  const elements = Object.fromEntries(["sort", "direction", "catch-rows", "sort-status"].map(id => [id, element()]));
  elements.sort.value = "name";
  elements.direction.value = "ascending";
  init(model, { getElementById: id => elements[id], createElement: element });
  const rows = elements["catch-rows"].children;
  assert.equal(rows.length, 4);
  const html = fs.readFileSync(__dirname + "/harbor-comparison.html", "utf8");
  for (const row of rows) {
    const heading = row.children[0];
    assert.equal(heading.scope, "row");
    for (const cell of row.children.slice(1)) {
      const ids = cell.attrs.headers.split(" ");
      assert.equal(ids[0], heading.id);
      assert.equal(ids.length, 3);
      for (const id of ids.slice(1)) assert.ok(html.includes('id="' + id + '"'));
    }
  }
  elements.sort.value = "evening";
  elements.direction.value = "descending";
  elements.direction.handlers.change();
  assert.match(elements["sort-status"].textContent, /evening total, descending/);
  assert.equal(elements["catch-rows"].children[0].children[0].textContent, "East Pier");
});
