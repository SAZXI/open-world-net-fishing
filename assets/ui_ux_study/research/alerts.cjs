// Fictional alert evaluation using a labeled set of events.
function reviewAlerts({ tp, fp, fn, tn }, { falseAlertCost = 1, missCost = 1 } = {}) {
  if (![tp, fp, fn, tn].every(n => Number.isSafeInteger(n) && n >= 0) ||
      ![falseAlertCost, missCost].every(n => Number.isFinite(n) && n >= 0)) {
    throw new RangeError("Use nonnegative counts and costs.");
  }
  const ratio = (a, b) => b ? a / b : null;
  return {
    precision: ratio(tp, tp + fp),
    recall: ratio(tp, tp + fn),
    specificity: ratio(tn, tn + fp),
    cost: fp * falseAlertCost + fn * missCost,
  };
}
const examples = {
  sensitive: { tp: 90, fp: 180, fn: 10, tn: 720 },
  selective: { tp: 70, fp: 45, fn: 30, tn: 855 },
};
if (require.main === module) {
  for (const missCost of [5, 10]) {
    console.log("Fictional cost per missed alert", missCost);
    for (const [name, counts] of Object.entries(examples)) {
      console.log(name, reviewAlerts(counts, { falseAlertCost: 1, missCost }));
    }
  }
}
module.exports = { reviewAlerts, examples };
