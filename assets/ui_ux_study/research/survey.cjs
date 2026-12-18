function summarize({ invited, responded, ineligible, skipped, ratings }) {
  const count = n => Number.isSafeInteger(n) && n >= 0;
  if (![invited, responded, ineligible, skipped].every(count) ||
      !Array.isArray(ratings) || ratings.length !== 5 || !ratings.every(count)) {
    throw new RangeError('Counts must be nonnegative safe integers; provide five rating counts.');
  }
  const rated = ratings.reduce((a, b) => a + b, 0);
  if (!Number.isSafeInteger(rated + skipped + ineligible) ||
      rated + skipped + ineligible !== responded || responded > invited) {
    throw new RangeError('Counts must reconcile with respondents and invitations.');
  }
  const eligibleRespondents = rated + skipped;
  const positive = ratings[3] + ratings[4];
  const fraction = (a, b) => b ? a / b : null;
  return {
    invitationResponseFraction: fraction(responded, invited), rated, eligibleRespondents, positive,
    positiveAmongRated: fraction(positive, rated),
    eligibleRespondentBounds: eligibleRespondents
      ? [positive / eligibleRespondents, (positive + skipped) / eligibleRespondents] : null,
  };
}

module.exports = { summarize };
if (require.main === module) {
  console.log(summarize({ invited: 20, responded: 12, ineligible: 2, skipped: 1, ratings: [1, 2, 3, 2, 1] }));
}
