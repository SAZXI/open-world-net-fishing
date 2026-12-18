// Synthetic research exercise. One outcome per independent participant.
function wilson(successes, total, z = 1.959963984540054) {
  if (!Number.isInteger(total) || total <= 0 || !Number.isInteger(successes) ||
      successes < 0 || successes > total || !Number.isFinite(z) || z <= 0) {
    throw new RangeError("Use valid binomial counts and a positive finite z score.");
  }
  const p = successes / total;
  const z2 = z * z;
  const denominator = 1 + z2 / total;
  const center = (p + z2 / (2 * total)) / denominator;
  const half = z * Math.sqrt(p * (1 - p) / total + z2 / (4 * total * total)) / denominator;
  return {
    rate: p,
    lower: successes === 0 ? 0 : Math.max(0, center - half),
    upper: successes === total ? 1 : Math.min(1, center + half),
  };
}
function summarize(group) {
  return {
    success: wilson(group.success, group.total),
    errors: wilson(group.errors, group.total),
    abandoned: wilson(group.abandoned, group.total),
  };
}
// Approximate unpooled normal interval for independent, sufficiently large groups.
function difference(a, b, z = 1.959963984540054) {
  const pa = wilson(a.success, a.total, z).rate;
  const pb = wilson(b.success, b.total, z).rate;
  if ([a, b].some(g => g.success < 10 || g.total - g.success < 10)) {
    throw new RangeError("Use a suitable score or exact method for sparse counts.");
  }
  const estimate = pb - pa;
  const se = Math.sqrt(pa * (1 - pa) / a.total + pb * (1 - pb) / b.total);
  return { estimate, lower: estimate - z * se, upper: estimate + z * se };
}
const synthetic = {
  A: { total: 60, success: 40, errors: 6, abandoned: 4 },
  B: { total: 60, success: 49, errors: 9, abandoned: 3 },
};
if (require.main === module) {
  const percent = n => (100 * n).toFixed(1) + "%";
  for (const [name, group] of Object.entries(synthetic)) {
    const result = summarize(group);
    console.log(`Variant ${name}, n=${group.total}`);
    for (const [metric, value] of Object.entries(result)) {
      console.log(`  ${metric}: ${percent(value.rate)} (95% Wilson ${percent(value.lower)}–${percent(value.upper)})`);
    }
  }
  console.log("Success difference B minus A: " +
    (100 * (synthetic.B.success / synthetic.B.total - synthetic.A.success / synthetic.A.total)).toFixed(1) +
    " percentage points (descriptive).");
  const d = difference(synthetic.A, synthetic.B);
  console.log(`Approximate 95% difference interval: ${(100*d.lower).toFixed(1)} to ${(100*d.upper).toFixed(1)} percentage points.`);
}
module.exports = { wilson, summarize, difference, synthetic };
