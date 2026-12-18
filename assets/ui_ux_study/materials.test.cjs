// Check local study references without requiring network access.
const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const root = path.resolve(__dirname, "../..");
const guide = path.join(root, "myrobloxgame/docs/06_References/UI and UX Design Learning Guide.md");
const brief = path.join(root, "myrobloxgame/docs/06_References/Market UI Design Brief.md");
const review = path.join(root, "myrobloxgame/docs/06_References/Market UI Design Review.md");
const capstone = path.join(root, "myrobloxgame/docs/06_References/UI UX Capstone - Appointment Booking.md");
const blueprint = path.join(root, "myrobloxgame/docs/06_References/Appointment Service Blueprint.md");
const consistency = path.join(root, "myrobloxgame/docs/06_References/Cross-Interface UI Consistency Review.md");

test("study documents link to existing local files", () => {
  const references = path.dirname(guide);
  const recent = ["Drift Isles Game UI and HUD Study Map.md", "UI UX Study Curriculum.md",
    "Button Hierarchy Visual Critique.md", "Design Strategy and Resource Use Practice.md",
    "License HUD Responsive Design Review.md", "License HUD Design Decision Memo.md",
    "Keyboard Focus Standards Practice.md", "UI UX Transfer Assessment - Museum Exchanges.md",
    "Visual Design History and Art Direction Practice.md",
    "Perceived Performance and Loading States Practice.md",
    "UI UX Design Field Reference.md",
    "Cosmetic Shop UI Design Review.md",
    "UI UX Practical Assessment Worked Submission.md",
    "Daily Tasks UX Case Study.md", "Fish Book UX Case Study.md", "NPC Quest UX Case Study.md",
    "UX Experiment Decision Review.md", "Story Dialogue Accessibility Case Study.md"].map(name => path.join(references, name));
  for (const file of [guide, brief, review, capstone, blueprint, consistency, ...recent, path.join(__dirname, "README.md")]) {
    const content = fs.readFileSync(file, "utf8");
    for (const match of content.matchAll(/!?\[[^\]]*\]\(([^)]+)\)/g)) {
      const url = match[1].split("#")[0];
      if (!url || /^[a-z]+:/i.test(url)) continue;
      const destination = path.resolve(path.dirname(file), decodeURIComponent(url));
      assert.ok(fs.existsSync(destination), `${file} links to missing ${url}`);
    }
  }
});
test("Obsidian study routes point to existing guide headings", () => {
  const content = fs.readFileSync(guide, "utf8");
  const headings = new Set([...content.matchAll(/^#{1,6} (.+)$/gm)].map(m => m[1].trim()));
  const links = [...content.matchAll(/\[\[#(.+?)(?:\\?\|[^\]]+)?\]\]/g)];
  assert.ok(links.length > 0);
  for (const link of links) assert.ok(headings.has(link[1]), `Missing heading: ${link[1]}`);
  const linked = new Set(links.map(link => link[1]));
  for (const heading of headings) {
    if (/^\d+\. /.test(heading)) assert.ok(linked.has(heading), `Unlinked section: ${heading}`);
  }
});

test("quest concept is a rendered PNG at the intended size", () => {
  const png = fs.readFileSync(path.join(__dirname, "research/quest-review-concept.png"));
  assert.equal(png.subarray(0, 8).toString("hex"), "89504e470d0a1a0a");
  assert.equal(png.readUInt32BE(16), 1200);
  assert.equal(png.readUInt32BE(20), 760);
});

test("license typography board is a rendered PNG at the intended size", () => {
  const png = fs.readFileSync(path.join(__dirname, "research/license-type-study.png"));
  assert.equal(png.subarray(0, 8).toString("hex"), "89504e470d0a1a0a");
  assert.equal(png.readUInt32BE(16), 1200);
  assert.equal(png.readUInt32BE(20), 570);
});
test("practice pages reference existing local assets and anchors", () => {
  for (const name of fs.readdirSync(__dirname).filter(name => name.endsWith(".html"))) {
    const content = fs.readFileSync(path.join(__dirname, name), "utf8");
    for (const match of content.matchAll(/(?:href|src)="([^"]+)"/g)) {
      const url = match[1];
      if (url.startsWith("#")) {
        assert.ok(content.includes(`id="${url.slice(1)}"`), `${name} missing ${url}`);
      } else if (!/^[a-z]+:/i.test(url)) {
        assert.ok(fs.existsSync(path.join(__dirname, url)), `${name} missing ${url}`);
      }
    }
  }
});
