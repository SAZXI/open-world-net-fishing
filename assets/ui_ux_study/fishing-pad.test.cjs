const test = require("node:test");
const assert = require("node:assert/strict");
const { FishingPad } = require("./fishing-pad.js");

function ready() {
  const pad = new FishingPad();
  pad.connect();
  return pad;
}
function press(pad, button) {
  pad.sample([]);
  pad.sample([button]);
}

test("holding a fishing action does not advance multiple phases", () => {
  const pad = ready();
  pad.sample(["A"]);
  for (let i = 0; i < 20; i++) pad.sample(["A"]);
  assert.equal(pad.phase, "soaking");
  press(pad, "A");
  assert.equal(pad.phase, "challenge");
});

test("opening and closing a book never also trigger fishing", () => {
  const pad = ready();
  press(pad, "A");
  press(pad, "Y");
  assert.equal(pad.screen, "book");
  press(pad, "A");
  assert.equal(pad.rareOnly, true);
  press(pad, "B");
  assert.equal(pad.screen, "play");
  assert.equal(pad.phase, "soaking");
  pad.sample(["B"]);
  assert.equal(pad.phase, "soaking");
  press(pad, "B");
  assert.equal(pad.phase, "idle");
});

test("held confirm cannot immediately close newly opened details", () => {
  const pad = ready();
  press(pad, "Y");
  press(pad, "Down");
  press(pad, "A");
  assert.equal(pad.screen, "detail");
  pad.sample(["A"]);
  assert.equal(pad.screen, "detail");
  press(pad, "B");
  assert.equal(pad.focus, "sardine");
});

test("a filtered-out detail returns focus to an available control", () => {
  const pad = ready();
  press(pad, "Y");
  press(pad, "Down");
  press(pad, "A");
  pad.setRareOnly(true);
  assert.equal(pad.screen, "book");
  assert.equal(pad.focus, "filter");
  assert.deepEqual(pad.controls(), ["filter", "moonfin", "close"]);
});

test("navigation wraps and keeps focus after filter changes", () => {
  const pad = ready();
  press(pad, "Y");
  press(pad, "Up");
  assert.equal(pad.focus, "close");
  press(pad, "Down");
  assert.equal(pad.focus, "filter");
  press(pad, "A");
  press(pad, "Down");
  assert.equal(pad.focus, "moonfin");
  pad.setRareOnly(false);
  assert.equal(pad.focus, "moonfin");
});

test("reconnecting with a held button does not activate it", () => {
  const pad = ready();
  pad.disconnect();
  pad.sample(["A"]);
  pad.connect(["A"]);
  pad.sample(["A"]);
  assert.equal(pad.phase, "idle");
  press(pad, "A");
  assert.equal(pad.phase, "soaking");
});

test("simultaneous actions have a single explicit priority", () => {
  const pad = ready();
  pad.sample(["A", "Y"]);
  assert.equal(pad.screen, "book");
  assert.equal(pad.phase, "idle");
  pad.sample(["A"]);
  assert.equal(pad.rareOnly, false);
});

test("phase can advance externally while the book is open", () => {
  const pad = ready();
  press(pad, "A");
  press(pad, "Y");
  pad.setPhase("challenge");
  assert.equal(pad.screen, "book");
  press(pad, "B");
  assert.equal(pad.phase, "challenge");
});

test("invalid input and phases are rejected", () => {
  const pad = ready();
  assert.throws(() => pad.sample(["A", "A"]));
  assert.throws(() => pad.connect(["unknown"]));
  assert.throws(() => pad.setPhase("unknown"));
});
