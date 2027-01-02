const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { screens, layout } = require("./market-dock-layout.js");
const root = path.resolve(__dirname, "../..");
const near = (a, b) => assert.ok(Math.abs(a - b) < 0.02, a + " != " + b);
const inside = (a, b) => a.x >= b.x - 1e-8 && a.y >= b.y - 1e-8 &&
  a.x + a.w <= b.x + b.w + 1e-8 && a.y + a.h <= b.y + b.h + 1e-8;
const overlaps = (a, b) => a.x < b.x + b.w && a.x + a.w > b.x &&
  a.y < b.y + b.h && a.y + a.h > b.y;

test("compact panel estimates match the recorded client measurements", () => {
  const sell = layout("sell", 666, 374, 58);
  near(sell.current.w, 271.77);
  near(sell.current.h, 246.84);
  near(sell.current.y, 34.58 + 58);
  near(sell.currentControls[0].w, 17.45);
  const nets = layout("nets", 666, 374, 58);
  near(nets.current.y - sell.current.y, 14.96);
  near(nets.current.h, 216.92);
  const boat = layout("boats", 666, 374, 58);
  near(boat.current.w, 269.28);
  near(boat.current.h, 196.97);
  near(boat.current.y, 59.51 + 58);
});

test("source panel and tab sizes still match the owning controllers", () => {
  const economy = fs.readFileSync(path.join(root, "src/StarterPlayer/StarterPlayerScripts/Economy/EconomyUiController.luau"), "utf8");
  const boats = fs.readFileSync(path.join(root, "src/StarterPlayer/StarterPlayerScripts/Boats/BoatUiController.luau"), "utf8");
  assert.match(economy, /marketModal.Size = UDim2.fromOffset\(436, \(if activeMarketTab == "Sell" then 396 else 348\) \+ \(if showTabs then 34 else 0\)\)/);
  assert.match(boats, /modalFrame.Size = UDim2.new\(1, -24, 1, -20\)/);
  for (const [source, name, width] of [[economy, "sellTabButton", 54], [economy, "netsTabButton", 56],
    [economy, "upgradesTabButton", 76]]) {
    assert.ok(source.includes(name + ".Size = UDim2.fromOffset(" + width + ", 28)"));
  }
  for (const name of ["boatsTabButton", "upgradesTabButton"]) {
    assert.ok(boats.includes(name + ".Size = UDim2.new(0.5, -3, 1, 0)"));
  }
});

test("proposed controls fit and remain separate at phone and desktop sizes", () => {
  for (const id of Object.keys(screens)) for (const [w, h, top] of [[666,374,58], [750,381,58], [1524,764,58]]) {
    const { safe, proposed: p } = layout(id, w, h, top);
    assert.ok(p);
    assert.ok(inside(p.panel, safe));
    const controls = [p.close, ...p.tabs];
    for (const c of controls) {
      assert.ok(c.w >= 44 && c.h >= 44);
      assert.ok(inside(c, p.panel));
      assert.equal(overlaps(c, p.body), false);
    }
    for (let i = 0; i < controls.length; i++) for (let j = i + 1; j < controls.length; j++)
      assert.equal(overlaps(controls[i], controls[j]), false);
  }
});

test("unsupported arrangements and invalid insets are explicit", () => {
  assert.equal(layout("sell", 90, 100).proposed, null);
  assert.throws(() => layout("unknown", 666, 374));
  assert.throws(() => layout("sell", 666, 374, 374));
  assert.throws(() => layout("sell", -1, 374));
});
