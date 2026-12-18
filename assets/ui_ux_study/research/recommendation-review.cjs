// Fictional evaluation of a suggestion that flags fish for human review.
function evaluate({ tp, fp, fn, tn }, { reviewCost, missCost }) {
  if (![tp, fp, fn, tn].every(n => Number.isSafeInteger(n) && n >= 0) ||
      ![reviewCost, missCost].every(n => Number.isFinite(n) && n >= 0)) {
    throw new RangeError("Use nonnegative counts and finite nonnegative costs.");
  }
  const total = tp + fp + fn + tn;
  if (!Number.isSafeInteger(total) || !total) throw new RangeError("A nonempty safe count is required.");
  const flagged = tp + fp;
  const positive = tp + fn;
  const cost = flagged * reviewCost + fn * missCost;
  if (!Number.isFinite(cost)) throw new RangeError("Cost exceeds numeric range.");
  return {
    total, flagged, positive,
    prevalence: positive / total,
    precision: flagged ? tp / flagged : null,
    recall: positive ? tp / positive : null,
    falsePositiveRate: fp + tn ? fp / (fp + tn) : null,
    cost,
  };
}
const example = {
  broad: { tp: 18, fp: 22, fn: 2, tn: 158 },
  strict: { tp: 14, fp: 6, fn: 6, tn: 174 },
};
if (require.main === module) {
  for (const [name, counts] of Object.entries(example)) {
    const result = evaluate(counts, { reviewCost: 0.5, missCost: 10 });
    const percent = n => n === null ? "undefined" : (100 * n).toFixed(1) + "%";
    console.log(name, {
      flagged: result.flagged, precision: percent(result.precision),
      recall: percent(result.recall), prevalence: percent(result.prevalence), cost: result.cost,
    });
  }
  console.log("Fictional costs include review effort and missed positives. They exclude other harms.");
}
module.exports = { evaluate, example };
