// Synthetic two-arm experiment diagnostics. Assignment must be independent 1:1.
function sampleRatioMismatch(a, b) {
  if (![a, b].every(n => Number.isSafeInteger(n) && n >= 0) ||
      !Number.isSafeInteger(a + b) || a + b === 0) {
    throw new RangeError("Use nonnegative assignment counts with a positive total.");
  }
  const n = a + b;
  const k = Math.min(a, b);
  // Exact two-sided binomial tail under p = 0.5, accumulated in log space.
  let logMass = -n * Math.LN2;
  for (let i = 0; i < k; i++) logMass += Math.log((n - i) / (i + 1));
  let logTail = logMass;
  for (let i = k; i > 0; i--) {
    logMass += Math.log(i / (n - i + 1));
    const high = Math.max(logTail, logMass);
    logTail = high + Math.log(Math.exp(logTail - high) + Math.exp(logMass - high));
  }
  const logP = k === Math.floor(n / 2) ? 0 : Math.min(0, Math.LN2 + logTail);
  return { p: Math.exp(logP), logP, expected: n / 2 };
}
function successBounds({ assigned, observed, success }) {
  if (![assigned, observed, success].every(n => Number.isSafeInteger(n) && n >= 0) ||
      assigned === 0 || observed > assigned || success > observed) {
    throw new RangeError("Counts must satisfy success ≤ observed ≤ assigned.");
  }
  const missing = assigned - observed;
  return { missing, lower: success / assigned, upper: (success + missing) / assigned };
}
function effectBounds(a, b) {
  const x = successBounds(a), y = successBounds(b);
  return { lower: y.lower - x.upper, upper: y.upper - x.lower };
}
if (require.main === module) {
  const a = { assigned: 80, observed: 76, success: 49 };
  const b = { assigned: 40, observed: 32, success: 25 };
  console.log("Fictional experiment, 1:1 independent assignment expected.");
  console.log("Assignment mismatch:", sampleRatioMismatch(a.assigned, b.assigned));
  console.log("Success bounds with missing outcomes:", { A: successBounds(a), B: successBounds(b) });
  console.log("B minus A bounds:", effectBounds(a, b));
}
module.exports = { sampleRatioMismatch, successBounds, effectBounds };
