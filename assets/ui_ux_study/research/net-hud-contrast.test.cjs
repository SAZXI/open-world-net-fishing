const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { states, evaluate } = require("./net-hud-contrast.cjs");
test("source-color estimates distinguish the active Auto state", () => {
  assert.ok(evaluate(states[0]).lowerBound < 3);
  for (const state of states.slice(1, 5)) assert.ok(evaluate(state).lowerBound > 4.5, state.name);
  assert.ok(evaluate(states.find(s => s.name === "Feedback gold")).lowerBound < 4.5);
  assert.ok(evaluate(states.find(s => s.name === "Feedback success")).lowerBound < 4.5);
});
test("a darker proposed green improves the white label bound", () => {
  const original = evaluate(states[0]).lowerBound;
  const revised = evaluate({ text: "#ffffff", panel: "#126044", alpha: 0.92 }).lowerBound;
  assert.ok(revised > 4.5 && revised > original);
});
test("the reviewed source still contains the recorded palette values", () => {
  const source = fs.readFileSync(path.resolve(__dirname,
    "../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/NetHudController.luau"), "utf8");
  for (const literal of ["Color3.fromRGB(38, 168, 114)", "Color3.new(1, 1, 1)",
    "Color3.fromRGB(214, 154, 48)", "Color3.fromRGB(25, 20, 10)",
    "Color3.fromRGB(24, 31, 44)", "Color3.fromRGB(245, 248, 255)",
    "Color3.fromRGB(24, 32, 44)", "Color3.fromRGB(18, 24, 34)",
    "Color3.fromRGB(250, 236, 175)", "Color3.fromRGB(168, 122, 24)",
    "Color3.fromRGB(34, 124, 94)", "Color3.fromRGB(64, 76, 94)",
    "Color3.fromRGB(132, 46, 52)", "Color3.fromRGB(32, 92, 68)"]) assert.ok(source.includes(literal), literal);
});
