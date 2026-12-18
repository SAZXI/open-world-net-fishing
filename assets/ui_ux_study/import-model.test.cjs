const { test } = require("node:test");
const assert = require("node:assert/strict");
const m = require("./import-model.js");
const mapping = { code: 0, name: 1, quantity: 2 };
const csv = "Code,Name,Quantity\nBOX-2,Map tube,4\nBOX-3,Notebook,8";
const act = (s, type, extra = {}) => m.transition(s, { type, ...extra });
const review = (text = csv) => act(m.create(), "review", { text, mapping });

test("CSV handles BOM, quoted commas, escaped quotes and embedded newlines", () => {
  assert.deepEqual(m.parseCSV('\uFEFFCode,Name,Quantity\r\nA,"Box, ""large""\nblue",2\r\n'),
    [["Code", "Name", "Quantity"], ["A", 'Box, "large"\nblue', "2"]]);
  assert.throws(() => m.parseCSV('a,b\nx,"unfinished'));
  assert.throws(() => m.parseCSV('a,b\nx,"y"z'));
  assert.throws(() => m.parseCSV("a,".repeat(51) + "\nx"));
});
test("mapping and row errors prevent partial imports", () => {
  assert.throws(() => m.preview(csv, { code: 0, name: 0, quantity: 2 }, []));
  const s = review("Code,Name,Quantity\nBOX-1,Duplicate,1\nNEW,New,-2\nNEW,Again,4\nBAD,Short");
  assert.equal(s.review.recordCount, 4);
  assert.equal(s.review.errors.length, 4);
  assert.equal(act(s, "commit"), s);
  assert.equal(s.inventory.length, 1);
});
test("review, commit, undo and another import preserve existing records", () => {
  const s = review();
  const done = act(s, "commit");
  assert.equal(done.inventory.length, 3);
  assert.equal(act(done, "commit"), done);
  const undone = act(done, "undo");
  assert.deepEqual(undone.inventory, m.create().inventory);
  assert.equal(act(undone, "new").screen, "edit");
  assert.equal(act(done, "new").inventory.length, 3);
});
test("stale reviews and undo cannot overwrite later changes", () => {
  const stale = act(act(review(), "external_change"), "commit");
  assert.equal(stale.screen, "edit");
  assert.match(stale.message, /Review/);
  const done = act(act(act(review(), "commit"), "external_change"), "undo");
  assert.equal(done.inventory.length, 3);
  assert.match(done.message, /Undo is unavailable/);
});
test("invalid quantities and duplicate normalized codes are explicit", () => {
  const p = m.preview("Code,Name,Quantity\na,First,1.5\nA,Second,1e3", mapping, []);
  assert.equal(p.errors.length, 3);
});
test("record ranges use source offsets across BOM, CRLF and quoted newlines", () => {
  const text = '\uFEFFCode,Name,Quantity\r\nA,"Box\nlarge",2\r\nB,Other,-1';
  const second = m.recordRange(text, 2), third = m.recordRange(text, 3);
  assert.equal(text.slice(second.start, second.end), 'A,"Box\nlarge",2');
  assert.equal(text.slice(third.start, third.end), "B,Other,-1");
  assert.throws(() => m.recordRange(text, 4));
});
