const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { layout, intersection, create, transition, presentation } = require("./story-hud-overlap.js");
const root = path.resolve(__dirname, "../..");
const near = (a, b) => assert.ok(Math.abs(a - b) < .02, a + " != " + b);

test("desktop dialogue overlaps the measured fishing controls", () => {
  const r = layout(1524, 764, 58, "dialogue", "idle");
  near(r.current.x, 542);
  near(r.current.y, 502 + 58);
  near(r.hud[0].x, 567);
  near(r.hud[0].y, 648 + 58);
  for (const c of r.collisions) near(c.h, 30);
  const banner = layout(1524, 764, 58, "banner", "idle");
  near(banner.current.y, 536 + 58);
  assert.ok(banner.collisions.every(c => c.area === 0));
});

test("compact menu can cover the banner and proposal defers it", () => {
  const r = layout(666, 374, 58, "banner", "idle", "dock");
  near(r.foreground.w, 269.28);
  assert.ok(r.covered.area > 0);
  assert.equal(r.proposed, null);
  assert.equal(r.reason, "open menu");
});

test("compact dialogue and banner match the observed client bounds", () => {
  const r = layout(666, 374, 58, "dialogue", "idle");
  near(r.current.x, 195.8667);
  near(r.current.y, 188.84 + 58);
  near(r.current.w, 274.2667);
  near(r.current.h, 109.7067);
  near(r.hud[0].x, 211.45);
  near(r.hud[0].y, 279.8466 + 58);
  for (const c of r.collisions) near(c.h, 18.7000);
  const banner = layout(666, 374, 58, "banner", "idle");
  near(banner.current.y, 210.0334 + 58);
  near(banner.current.w, 230.6333);
  assert.ok(banner.collisions.every(c => c.area === 0));
});

test("compact dock and market coverage matches the live dialogue review", () => {
  const dock = layout(666, 374, 58, "dialogue", "idle", "dock");
  near(dock.covered.w, 269.28);
  near(dock.covered.h, 67.6467);
  const named = (r, name) => r.details.find(d => d.name === name);
  near(named(dock, "Dialogue text").coveredFraction * 44.88, 29);
  near(named(dock, "Skip").coveredFraction, 1);
  near(named(dock, "Next").coveredFraction, 0);
  const market = layout(666, 374, 58, "dialogue", "idle", "market");
  near(market.covered.h, 92.58);
  near(named(market, "Dialogue text").coveredFraction, 1);
  near(named(market, "Next").coveredFraction * 17.4533, 6.56);
  const gear = layout(666, 374, 58, "dialogue", "idle", "marketGear");
  assert.ok(gear.foreground.h < market.foreground.h);
});

test("exclusive presentation retains the line while a menu is open", () => {
  let source = create("source"), proposal = create("exclusive");
  for (const action of ["unlock", "watch", "dock", "next"]) {
    source = transition(source, action);
    proposal = transition(proposal, action);
  }
  assert.equal(presentation(source).line, 2);
  assert.equal(presentation(proposal).story, "deferred");
  assert.equal(presentation(proposal).line, 1);
  proposal = transition(proposal, "close");
  assert.equal(presentation(proposal).story, "dialogue");
  assert.equal(transition(proposal, "next").line, 2);
});

test("unlock during a menu remains available after closing", () => {
  let s = create("exclusive");
  for (const action of ["market", "unlock"]) s = transition(s, action);
  assert.equal(presentation(s).story, "deferred");
  s = transition(s, "close");
  assert.equal(presentation(s).story, "banner");
  assert.equal(transition(s, "watch").line, 1);
});

test("proposed story placement clears fishing bounds or explicitly defers", () => {
  for (const [w, h, top] of [[1524,764,58], [666,374,58], [320,240,36]])
    for (const story of ["banner", "dialogue"]) for (const phase of ["idle", "soaking", "challenge"]) {
      const r = layout(w, h, top, story, phase);
      if (r.proposed) {
        assert.ok(r.proposed.y >= top + 12);
        assert.ok(r.hud.every(hud => intersection(r.proposed, hud).area === 0));
      } else assert.equal(r.reason, "insufficient space");
    }
});

test("source dimensions and layer order remain consistent with the study", () => {
  const s = fs.readFileSync(path.join(root, "src/StarterPlayer/StarterPlayerScripts/Story/StoryUiController.luau"), "utf8");
  assert.match(s, /screenGui.DisplayOrder = 12\b/);
  assert.match(s, /bannerFrame.Size = UDim2.fromOffset\(370, 58\)/);
  assert.match(s, /modalFrame.Size = UDim2.fromOffset\(440, 176\)/);
  assert.match(s, /modalFrame.Position = UDim2.new\(0.5, 0, 1, -28\)/);
  assert.throws(() => layout(666, 374, 58, "dialogue", "idle", "unknown"));
});
