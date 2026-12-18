// Planning approximation for two independent proportions, equal allocation.
function normalCdf(x) {
  const t = 1 / (1 + 0.2316419 * Math.abs(x));
  const tail = Math.exp(-x * x / 2) / Math.sqrt(2 * Math.PI) * t *
    (0.319381530 + t * (-0.356563782 + t * (1.781477937 + t * (-1.821255978 + t * 1.330274429))));
  return x >= 0 ? 1 - tail : tail;
}
function quantile(p) {
  let lo = -10, hi = 10;
  for (let i = 0; i < 80; i++) {
    const mid = (lo + hi) / 2;
    if (normalCdf(mid) < p) lo = mid;
    else hi = mid;
  }
  return (lo + hi) / 2;
}
function planStudy({ baseline, target, alpha = 0.05, power = 0.8, loss = 0 }) {
  const valid = x => Number.isFinite(x) && x > 0 && x < 1;
  if (!valid(baseline) || !valid(target) || baseline === target ||
      !valid(alpha) || alpha < 1e-6 || !valid(power) || power <= 0.5 || power > 1 - 1e-6 ||
      !Number.isFinite(loss) || loss < 0 || loss >= 1) {
    throw new RangeError("Use distinct probabilities in (0, 1), alpha ≥ 0.000001, power in (0.5, 0.999999] and loss in [0, 1).");
  }
  const mean = (baseline + target) / 2;
  const nullVariance = 2 * mean * (1 - mean);
  const alternativeVariance = baseline * (1 - baseline) + target * (1 - target);
  const raw = (quantile(1 - alpha / 2) * Math.sqrt(nullVariance) +
    quantile(power) * Math.sqrt(alternativeVariance)) ** 2 / (target - baseline) ** 2;
  const analyzedPerArm = Math.ceil(raw);
  const recruitPerArm = Math.ceil(analyzedPerArm / (1 - loss));
  if (!Number.isSafeInteger(recruitPerArm * 2)) throw new RangeError("Requested sample exceeds safe numeric limits.");
  return { analyzedPerArm, recruitPerArm, totalRecruit: recruitPerArm * 2 };
}
if (require.main === module) {
  for (const target of [0.55, 0.60, 0.65]) {
    console.log({ baseline: 0.5, target, ...planStudy({ baseline: 0.5, target, loss: 0.1 }) });
  }
}
module.exports = { planStudy };
