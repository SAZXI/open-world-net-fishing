const { test } = require("node:test");
const assert = require("node:assert/strict");
const { summarizeDiary, example } = require("./diary.cjs");

test("missing responses and zero attempts remain distinct", () => {
  const { byDay } = summarizeDiary(example, 1, 3);
  assert.equal(byDay[0].responses, 3);
  assert.equal(byDay[0].missing, 1);
  assert.equal(byDay[0].zeroAttempts, 1);
  assert.equal(byDay[2].missing, 2);
});
test("pooled and participant-weighted rates answer different questions", () => {
  const { byDay, changes, meanPairedChange } = summarizeDiary(example, 1, 3);
  assert.equal(byDay[0].pooledRate, 7 / 12);
  assert.equal(byDay[0].meanParticipantRate, 0.75);
  assert.equal(byDay[2].pooledRate, 0.75);
  assert.equal(byDay[2].meanParticipantRate, 0.65);
  assert.equal(changes.length, 2);
  assert.ok(Math.abs(meanPairedChange + 0.1) < 1e-10);
});
test("empty activity has no rate and no paired change", () => {
  const result = summarizeDiary({ participants: ["A"], days: [1, 2], entries: [] }, 1, 2);
  assert.equal(result.byDay[0].pooledRate, null);
  assert.equal(result.meanPairedChange, null);
});
test("reject duplicate and inconsistent entries", () => {
  assert.throws(() => summarizeDiary({ ...example, entries: [...example.entries, example.entries[0]] }, 1, 3), RangeError);
  assert.throws(() => summarizeDiary({ ...example, entries: [{ participant: "A", day: 1, attempts: 1, success: 2 }] }, 1, 3), RangeError);
});
