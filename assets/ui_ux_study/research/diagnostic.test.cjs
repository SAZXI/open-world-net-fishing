const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { questions, summarize, shuffleOptions } = require("./diagnostic.cjs");

test("questions cover distinct domains and link to real guide sections", () => {
  const guide = fs.readFileSync(path.resolve(__dirname, "../../../myrobloxgame/docs/06_References/UI and UX Design Learning Guide.md"), "utf8");
  const domains = new Set(questions.map(q => q.domain));
  for (const domain of ["Research", "Visual hierarchy", "Accessibility", "Human–AI interaction", "Motion", "Spatial interaction", "Strategy", "Collaboration", "Voice interaction", "Quantitative research"]) {
    assert.ok(domains.has(domain), domain);
  }
  assert.equal(domains.size, 20);
  assert.equal(new Set(questions.map(q => q.id)).size, questions.length);
  for (const q of questions) {
    assert.ok(guide.split(/\r?\n/).includes(`## ${q.section}`), q.section);
    assert.equal(new Set(q.options).size, 3);
    assert.ok(Number.isInteger(q.answer) && q.answer >= 0 && q.answer < 3);
    assert.ok(q.why.length > 0);
  }
});

test("shuffled choices retain their original answer identities", () => {
  for (const q of questions) {
    const display = shuffleOptions(q, () => 0);
    assert.deepEqual([...display.originalIndices].sort(), [0, 1, 2]);
    assert.equal(display.options[display.originalIndices.indexOf(q.answer)], q.options[q.answer]);
  }
});
test("summaries distinguish correct, incorrect, skipped and unanswered", () => {
  const [first, second, third] = questions;
  const result = summarize([{ id: first.id, choice: first.answer }, { id: second.id, choice: null },
    { id: third.id, choice: (third.answer + 1) % 3 }]);
  assert.deepEqual([result[0].correct, result[0].attempted, result[0].skipped], [1, 1, 1]);
  assert.deepEqual([result[1].correct, result[1].attempted, result[1].skipped], [0, 1, 0]);
  assert.equal(result[2].attempted, 0);
});
test("invalid and duplicate answers are rejected", () => {
  const answer = { id: questions[0].id, choice: 0 };
  assert.throws(() => summarize([answer, answer]), TypeError);
  assert.throws(() => summarize([{ id: "missing", choice: 0 }]), TypeError);
  assert.throws(() => summarize([{ ...answer, choice: 3 }]), TypeError);
});
