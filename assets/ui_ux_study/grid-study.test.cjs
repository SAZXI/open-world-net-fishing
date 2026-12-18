const test = require("node:test");
const assert = require("node:assert/strict");
const model = require("./grid-study.js");
const init = require("./grid-study-ui.js");

test("navigation clamps at edges and supports row and grid boundaries", () => {
  assert.deepEqual(model.move(0, 0, "ArrowLeft", false, 3, 2), { row: 0, col: 0 });
  assert.deepEqual(model.move(1, 0, "ArrowDown", false, 3, 2), { row: 2, col: 0 });
  assert.deepEqual(model.move(1, 0, "End", false, 3, 2), { row: 1, col: 1 });
  assert.deepEqual(model.move(1, 0, "End", true, 3, 2), { row: 2, col: 1 });
  assert.deepEqual(model.move(2, 1, "Home", true, 3, 2), { row: 0, col: 0 });
  assert.throws(() => model.move(3, 0, "ArrowUp", false, 3, 2), RangeError);
});

test("quantities accept whole numbers only", () => {
  for (const value of ["0", "3", "999"]) assert.equal(model.validQuantity(value), true);
  for (const value of ["", "-1", "1.5", "1000", "0000", "abc", " 2"]) assert.equal(model.validQuantity(value), false);
});

test("grid has one tab stop and saves or cancels edits", () => {
  function element() {
    return {
      children: [], handlers: {}, attrs: {},
      appendChild(child) { this.children.push(child); },
      replaceChildren(...children) { this.children = children; },
      addEventListener(key, fn) { this.handlers[key] = fn; },
      setAttribute(key, value) { this.attrs[key] = value; },
      removeAttribute(key) { delete this.attrs[key]; },
      focus() {}, select() {},
    };
  }
  const elements = Object.fromEntries(["grid-body", "grid-status", "grid-reset", "grid-edit", "grid-edit-actions", "grid-save", "grid-cancel"].map(id => [id, element()]));
  init(model, { getElementById: id => elements[id], createElement: element });
  const rows = elements["grid-body"].children;
  const cells = rows.flatMap(row => row.children);
  assert.equal(cells.filter(cell => cell.tabIndex === 0).length, 1);
  const key = (target, key) => target.handlers.keydown({ key, preventDefault() {}, stopPropagation() {} });
  key(cells[0], "ArrowRight");
  assert.equal(cells[1].tabIndex, 0);
  key(cells[1], "Enter");
  let input = cells[1].children[0];
  input.value = "7";
  key(input, "Enter");
  assert.deepEqual(cells[1].children, ["7"]);
  key(cells[1], "F2");
  input = cells[1].children[0];
  input.value = "12";
  key(input, "Escape");
  assert.deepEqual(cells[1].children, ["7"]);
  key(cells[1], "Enter");
  input = cells[1].children[0];
  input.value = "-1";
  key(input, "Enter");
  assert.match(elements["grid-status"].textContent, /whole quantity/);
  assert.equal(cells[1].children[0], input);
  assert.equal(input.attrs["aria-invalid"], "true");
  assert.equal(elements["grid-edit-actions"].hidden, false);
  input.value = "009";
  input.handlers.input();
  assert.equal(input.attrs["aria-invalid"], undefined);
  elements["grid-save"].handlers.click();
  assert.deepEqual(cells[1].children, ["9"]);
  assert.equal(elements["grid-edit-actions"].hidden, true);
  key(cells[1], "Enter");
  cells[1].children[0].value = "10";
  elements["grid-cancel"].handlers.click();
  assert.deepEqual(cells[1].children, ["9"]);
  assert.equal(elements["grid-reset"].disabled, false);
});
