const { test } = require('node:test');
const assert = require('node:assert/strict');
const { participants, results, interviews, jointDisplay } = require('./mixed-methods.cjs');

test('joint display preserves outcomes, missing data and experience groups', () => {
  const rows = jointDisplay(participants, results, interviews);
  const row = rows.find(r => r.task === 'find-requirement' && r.experience === 'new');
  assert.deepEqual(row.counts, { independent: 2, assisted: 2, failed: 1, unknown: 1 });
  assert.equal(row.enrolled, 6);
  assert.equal(row.observed, 5);
  assert.equal(row.notes.find(n => n.id === 'P04').outcome, 'independent');
  assert.equal(rows.reduce((n, r) => n + r.enrolled, 0), 24);
});
test('duplicate observations and unmatched interviews cannot silently join', () => {
  assert.throws(() => jointDisplay(participants, [...results, results[0]], interviews), /Invalid observation/);
  assert.throws(() => jointDisplay(participants, results, [{ ...interviews[0], id: 'missing' }]), /Unlinked/);
  assert.throws(() => jointDisplay([...participants, participants[0]], results, interviews), /Invalid participant/);
});
test('interview counts are not treated as participant outcome counts', () => {
  const a = jointDisplay(participants, results, []);
  const b = jointDisplay(participants, results, interviews);
  assert.deepEqual(a.map(r => r.counts), b.map(r => r.counts));
});
