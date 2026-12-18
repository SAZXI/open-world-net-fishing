const test = require("node:test");
const assert = require("node:assert/strict");
const { createState, transition, focusAfterSale } = require("./market-model.js");
const select = (s, id, checked = true) => transition(s, { type: "select", id, checked });
const begin = s => transition(s, { type: "begin" });
const resolve = (s, ok) => transition(s, { type: "resolve", ok });

test("focus recovery prefers a retained selection, then a nearby row", () => {
  const fish = createState().fish;
  assert.equal(focusAfterSale(fish, ["ray"], 0), "ray");
  assert.equal(focusAfterSale(fish.slice(0, 2), [], 2), "perch");
  assert.equal(focusAfterSale([], [], 0), null);
});

test("empty selection and unknown fish cannot start a sale", () => {
  const s = createState();
  assert.equal(select(s, "unknown"), s);
  assert.equal(begin(s), s);
  assert.equal(resolve(s, true), s);
});
test("selection is reversible and cannot duplicate items", () => {
  let s = select(createState(), "minnow");
  s = select(s, "minnow");
  assert.deepEqual(s.selected, ["minnow"]);
  s = select(s, "minnow", false);
  assert.deepEqual(s.selected, []);
});
test("pending sale locks selection and ignores repeat requests", () => {
  const s = begin(select(createState(), "minnow"));
  assert.equal(begin(s), s);
  assert.equal(select(s, "perch"), s);
});
test("successful sale changes only selected fish and credits exact value", () => {
  const s = resolve(begin(select(select(createState(), "minnow"), "perch")), true);
  assert.equal(s.coins, 980);
  assert.deepEqual(s.fish.map(f => f.id), ["ray"]);
  assert.deepEqual(s.selected, []);
  assert.equal(s.pending, null);
  assert.equal(resolve(s, true), s);
});
test("rejection preserves inventory and balance and allows retry", () => {
  const initial = select(createState(), "ray");
  const s = resolve(begin(initial), false);
  assert.deepEqual(s.fish, initial.fish);
  assert.equal(s.coins, initial.coins);
  assert.deepEqual(s.selected, ["ray"]);
  assert.equal(resolve(begin(s), true).coins, 1420);
});

test("sell-all snapshots the full inventory without changing the prior selection", () => {
  const initial = select(createState(), "minnow");
  const pending = transition(initial, { type: "beginAll" });
  assert.deepEqual(pending.pending, ["minnow", "perch", "ray"]);
  assert.deepEqual(pending.selected, ["minnow"]);
  assert.deepEqual(resolve(pending, false).selected, ["minnow"]);
  assert.match(resolve(pending, false).message, /Choose Sell all to try again/);
  assert.equal(resolve(pending, true).coins, 1900);
  assert.equal(transition(pending, { type: "beginAll" }), pending);
  const empty = resolve(pending, true);
  assert.equal(transition(empty, { type: "beginAll" }), empty);
});
test("reset restores initial data", () => {
  const s = resolve(begin(select(createState(), "ray")), true);
  assert.deepEqual(transition(s, { type: "reset" }), createState());
});

test("every selection subset preserves inventory and balance invariants", () => {
  const initial = createState();
  for (let mask = 1; mask < (1 << initial.fish.length); mask++) {
    let s = createState();
    const selected = initial.fish.filter((_, i) => mask & (1 << i));
    for (const fish of selected) s = select(s, fish.id);
    const pending = begin(s);
    const rejected = resolve(pending, false);
    assert.deepEqual(rejected.fish, initial.fish);
    assert.equal(rejected.coins, initial.coins);
    const sold = resolve(pending, true);
    assert.equal(sold.coins, initial.coins + selected.reduce((sum, f) => sum + f.price, 0));
    assert.deepEqual(sold.fish, initial.fish.filter(f => !selected.includes(f)));
    assert.equal(new Set(sold.fish.map(f => f.id)).size, sold.fish.length);
  }
});
