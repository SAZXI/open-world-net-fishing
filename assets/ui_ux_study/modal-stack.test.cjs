const test = require("node:test");
const assert = require("node:assert/strict");
const { ModalStack } = require("./modal-stack.js");

test("nested confirmation retains input ownership until both dialogs close", () => {
  const state = new ModalStack();
  state.focus = "market";
  state.open("market", ["close", "fish", "sell"]);
  state.focusControl("sell");
  state.open("confirm", ["cancel", "confirm"]);
  assert.equal(state.gameplayAllowed, false);
  assert.equal(state.focusControl("fish"), false);
  assert.equal(state.close("market"), false);
  assert.equal(state.close("confirm"), true);
  assert.equal(state.focus, "sell");
  assert.equal(state.gameplayAllowed, false);
  state.close("market", ["market"]);
  assert.equal(state.focus, "market");
  assert.equal(state.gameplayAllowed, true);
});

test("missing return focus falls back to an available control", () => {
  const state = new ModalStack();
  state.focus = "removed";
  state.open("market", ["close"]);
  state.close("market", ["inventory"]);
  assert.equal(state.focus, "inventory");
});

test("duplicate dialogs and empty controls are rejected", () => {
  const state = new ModalStack();
  assert.throws(() => state.open("market", []));
  state.open("market", ["close"]);
  assert.throws(() => state.open("market", ["close"]));
});

test("refreshing a covered dialog does not steal focus or restore a removed control", () => {
  const state = new ModalStack();
  state.open("market", ["close", "fish", "sell"]);
  state.focusControl("sell");
  state.open("confirm", ["cancel", "confirm"]);
  state.updateControls("market", ["close", "remaining-fish"]);
  assert.equal(state.focus, "cancel");
  state.close("confirm");
  assert.equal(state.focus, "close");
});

test("refreshing the active dialog preserves or safely relocates focus", () => {
  const state = new ModalStack();
  state.open("market", ["close", "fish"]);
  state.focusControl("fish");
  state.updateControls("market", ["close", "fish", "sell"]);
  assert.equal(state.focus, "fish");
  state.updateControls("market", ["close", "sell"]);
  assert.equal(state.focus, "close");
  assert.throws(() => state.updateControls("market", []));
  assert.equal(state.updateControls("missing", ["close"]), false);
});
