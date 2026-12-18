// Fixed families of valid p-values. No correction repairs an invalid study design.
function validate(values) {
  if (!Array.isArray(values) || !values.length ||
      values.some(p => !Number.isFinite(p) || p < 0 || p > 1))
    throw new RangeError("Use a nonempty array of p-values in [0, 1].");
}
function independentFamilyRisk(alpha, count) {
  if (!Number.isFinite(alpha) || alpha < 0 || alpha > 1 ||
      !Number.isSafeInteger(count) || count < 1) throw new RangeError("Invalid risk inputs.");
  if (alpha === 0 || alpha === 1) return alpha;
  return -Math.expm1(count * Math.log1p(-alpha));
}
function bonferroni(values) {
  validate(values);
  return values.map(p => Math.min(1, p * values.length));
}
function holm(values) {
  validate(values);
  const sorted = values.map((p, index) => ({ p, index })).sort((a, b) => a.p - b.p);
  const adjusted = Array(values.length);
  let previous = 0;
  sorted.forEach(({ p, index }, rank) => {
    previous = Math.max(previous, Math.min(1, (values.length - rank) * p));
    adjusted[index] = previous;
  });
  return adjusted;
}
if (require.main === module) {
  const p = [0.04, 0.012, 0.2, 0.007, 0.03];
  console.log("Independent all-null risk at five 5% tests:", independentFamilyRisk(0.05, 5));
  console.table(p.map((raw, i) => ({ test: i + 1, raw, Bonferroni: bonferroni(p)[i], Holm: holm(p)[i] })));
  console.log("Fictional fixed family. Interpret adjusted values with the prespecified analysis plan.");
}
module.exports = { independentFamilyRisk, bonferroni, holm };
