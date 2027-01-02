const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { states, evaluate } = require("./net-hud-contrast.cjs");
test("source-color estimates distinguish the active Auto state", () => {
  assert.ok(evaluate(states[0]).lowerBound > 4.5);
  for (const state of states.slice(1, 5)) assert.ok(evaluate(state).lowerBound > 4.5, state.name);
  assert.ok(evaluate(states.find(s => s.name === "Feedback gold")).lowerBound < 4.5);
  assert.ok(evaluate(states.find(s => s.name === "Feedback success")).lowerBound < 4.5);
});
test("a darker proposed green improves the white label bound", () => {
  const original = evaluate({ text: "#ffffff", panel: "#26a872", alpha: 0.92 }).lowerBound;
  const revised = evaluate({ text: "#ffffff", panel: "#126044", alpha: 0.92 }).lowerBound;
  assert.ok(revised > 4.5 && revised > original);
});
test("the reviewed source still contains the recorded palette values", () => {
  const source = fs.readFileSync(path.resolve(__dirname,
    "../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/NetHudController.luau"), "utf8");
  for (const literal of ["Color3.fromRGB(26, 83, 72)", "NauticalUi.Colors.Sea",
    "Color3.fromRGB(78, 61, 39)", "NauticalUi.Colors.LightBrass",
    "NauticalUi.Colors.Panel", "NauticalUi.Colors.Cream",
    "Color3.fromRGB(24, 32, 44)", "Color3.fromRGB(18, 24, 34)",
    "Color3.fromRGB(168, 122, 24)",
    "Color3.fromRGB(34, 124, 94)", "Color3.fromRGB(64, 76, 94)",
    "Color3.fromRGB(132, 46, 52)", "Color3.fromRGB(32, 92, 68)"]) assert.ok(source.includes(literal), literal);
});
