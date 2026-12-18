// Equal-variance Gaussian signal detection model for a fictional alert score.
function normalCdf(x) {
  if (typeof x !== "number" || Number.isNaN(x)) throw new RangeError("Invalid normal score");
  if (x === Infinity) return 1;
  if (x === -Infinity) return 0;
  // Polynomial approximation to the standard normal tail.
  const z = Math.abs(x), t = 1 / (1 + 0.2316419 * z);
  const tail = Math.exp(-z * z / 2) / Math.sqrt(2 * Math.PI) *
    t * (0.319381530 + t * (-0.356563782 + t * (1.781477937 + t * (-1.821255978 + t * 1.330274429))));
  return x === 0 ? 0.5 : x > 0 ? 1 - tail : tail;
}
function evaluate({ separation, threshold, prevalence, missCost, falseAlarmCost, volume = 1000 }) {
  if (![separation, threshold, prevalence, missCost, falseAlarmCost, volume].every(Number.isFinite) ||
      separation <= 0 || prevalence <= 0 || prevalence >= 1 || missCost <= 0 || falseAlarmCost <= 0 || volume <= 0) {
    throw new RangeError("Invalid model parameters");
  }
  const hitRate = normalCdf(separation - threshold);
  const falseAlarmRate = normalCdf(-threshold);
  const hits = volume * prevalence * hitRate;
  const misses = volume * prevalence * normalCdf(threshold - separation);
  const falseAlarms = volume * (1 - prevalence) * falseAlarmRate;
  const correctRejections = volume * (1 - prevalence) * normalCdf(threshold);
  return { hitRate, falseAlarmRate, hits, misses, falseAlarms, correctRejections,
    precision: hits + falseAlarms ? hits / (hits + falseAlarms) : null,
    cost: misses * missCost + falseAlarms * falseAlarmCost };
}
function optimalThreshold({ separation, prevalence, missCost, falseAlarmCost }) {
  if (![separation, prevalence, missCost, falseAlarmCost].every(Number.isFinite) ||
      separation <= 0 || prevalence <= 0 || prevalence >= 1 || missCost <= 0 || falseAlarmCost <= 0) {
    throw new RangeError("Invalid model parameters");
  }
  return separation / 2 + (Math.log(falseAlarmCost) + Math.log1p(-prevalence) - Math.log(missCost) - Math.log(prevalence)) / separation;
}
if (require.main === module) {
  for (const prevalence of [0.01, 0.1, 0.5]) {
    const params = { separation: 2, prevalence, missCost: 10, falseAlarmCost: 1 };
    const threshold = optimalThreshold(params);
    console.log({ prevalence, threshold: threshold.toFixed(3),
      ...Object.fromEntries(Object.entries(evaluate({ ...params, threshold })).map(([k, v]) => [k, v === null ? null : +v.toFixed(3)])) });
  }
}
module.exports = { normalCdf, evaluate, optimalThreshold };
