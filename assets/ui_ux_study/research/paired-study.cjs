const { sampleRatioMismatch } = require("./experiment-quality.cjs");

// Binomial CDF in log space. Used for conservative Clopper–Pearson bounds.
function binomialCdf(k, n, p) {
  if (k < 0) return 0;
  if (k >= n || p === 0) return 1;
  if (p === 1) return 0;
  const logP = Math.log(p), logQ = Math.log1p(-p);
  let mass = n * logQ, sum = mass;
  for (let i = 0; i < k; i++) {
    mass += Math.log(n - i) - Math.log(i + 1) + logP - logQ;
    const high = Math.max(sum, mass);
    sum = high + Math.log(Math.exp(sum - high) + Math.exp(mass - high));
  }
  return Math.min(1, Math.exp(sum));
}
function exactBinomialInterval(k, n, alpha) {
  if (!Number.isSafeInteger(n) || n < 1 || n > 10000 ||
      !Number.isSafeInteger(k) || k < 0 || k > n ||
      !Number.isFinite(alpha) || alpha <= 0 || alpha >= 1)
    throw new RangeError("Use 1–10,000 trials, valid successes and alpha in (0, 1).");
  const tail = alpha / 2;
  function invert(probability, increasing) {
    let lo = 0, hi = 1;
    for (let i = 0; i < 60; i++) {
      const mid = (lo + hi) / 2;
      if ((probability(mid) < tail) === increasing) lo = mid;
      else hi = mid;
    }
    return (lo + hi) / 2;
  }
  return {
    lower: k === 0 ? 0 : invert(p => binomialCdf(n - k, n, 1 - p), true),
    upper: k === n ? 1 : invert(p => binomialCdf(k, n, p), false)
  };
}
// Each discordant category is a binomial marginal. Bonferroni gives
// simultaneous coverage of at least 1-alpha, without assuming independence
// between those two category counts. The resulting difference can be wide.
function differenceInterval({ aOnly, bOnly, total }, alpha = 0.05) {
  if (!Number.isFinite(alpha) || alpha <= 0 || alpha >= 1 ||
      !Number.isSafeInteger(aOnly) || !Number.isSafeInteger(bOnly) ||
      aOnly < 0 || bOnly < 0 || aOnly + bOnly > total)
    throw new RangeError("Invalid discordant counts.");
  const a = exactBinomialInterval(aOnly, total, alpha / 2);
  const b = exactBinomialInterval(bOnly, total, alpha / 2);
  return { lower: Math.max(-1, b.lower - a.upper), upper: Math.min(1, b.upper - a.lower) };
}

// One binary outcome per design per independent participant.
function analyze({ both, aOnly, bOnly, neither }) {
  if (![both, aOnly, bOnly, neither].every(n => Number.isSafeInteger(n) && n >= 0)) {
    throw new RangeError("Use nonnegative paired counts.");
  }
  const total = both + aOnly + bOnly + neither;
  if (!Number.isSafeInteger(total) || total === 0) throw new RangeError("At least one valid pair is required.");
  const discordant = aOnly + bOnly;
  // Under the paired null, discordant outcomes have equal probability in either direction.
  const p = discordant ? sampleRatioMismatch(aOnly, bOnly).p : 1;
  const aRate = (both + aOnly) / total, bRate = (both + bOnly) / total;
  return { total, aRate, bRate, difference: bRate - aRate, discordant, exactMcNemarP: p };
}
const example = { both: 8, aOnly: 2, bOnly: 8, neither: 2 };
if (require.main === module) {
  const result = analyze(example);
  console.log("Fictional paired study:", result);
  console.log("Conservative 95% difference interval:", differenceInterval({ ...example, total: result.total }));
  console.log("A and B were attempted by the same participants. Exact test uses discordant pairs.");
}
module.exports = { analyze, example, exactBinomialInterval, differenceInterval };
