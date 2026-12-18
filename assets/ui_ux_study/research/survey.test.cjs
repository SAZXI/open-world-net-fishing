const { test } = require('node:test');
const assert = require('node:assert/strict');
const { summarize } = require('./survey.cjs');
const sample = { invited: 20, responded: 12, ineligible: 2, skipped: 1, ratings: [1, 2, 3, 2, 1] };
test('separates rated answers from skipped eligible answers', () => {
  const result = summarize(sample);
  assert.equal(result.invitationResponseFraction, 0.6);
  assert.equal(result.positiveAmongRated, 1 / 3);
  assert.deepEqual(result.eligibleRespondentBounds, [0.3, 0.4]);
});
test('handles empty denominators', () => {
  const result = summarize({ invited: 0, responded: 0, ineligible: 0, skipped: 0, ratings: [0, 0, 0, 0, 0] });
  assert.equal(result.invitationResponseFraction, null);
  assert.equal(result.positiveAmongRated, null);
  assert.equal(result.eligibleRespondentBounds, null);
});
test('bounds include all possible skipped answers', () => {
  const result = summarize({ invited: 4, responded: 4, ineligible: 0, skipped: 4, ratings: [0, 0, 0, 0, 0] });
  assert.equal(result.positiveAmongRated, null);
  assert.deepEqual(result.eligibleRespondentBounds, [0, 1]);
});
test('rejects invalid and inconsistent counts', () => {
  for (const change of [{ invited: 2 }, { skipped: -1 }, { responded: 11 }, { ratings: [1, 2] }, { skipped: 0.5 }]) {
    assert.throws(() => summarize({ ...sample, ...change }), RangeError);
  }
});
