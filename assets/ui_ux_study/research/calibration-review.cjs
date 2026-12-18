// Binary probability forecasts. Bins are descriptive and depend on sample size.
function assess(records, binCount = 10) {
  if (!Array.isArray(records) || !records.length || !Number.isSafeInteger(binCount) || binCount < 1 || binCount > 100) {
    throw new RangeError("Provide observations and 1–100 bins.");
  }
  const bins = Array.from({ length: binCount }, () => ({ count: 0, probabilitySum: 0, positives: 0 }));
  let squaredError = 0, positives = 0;
  for (const { probability, outcome } of records) {
    if (!Number.isFinite(probability) || probability < 0 || probability > 1 || ![0, 1].includes(outcome)) {
      throw new RangeError("Use probabilities from 0 to 1 and binary outcomes.");
    }
    const bin = bins[Math.min(binCount - 1, Math.floor(probability * binCount))];
    bin.count++;
    bin.probabilitySum += probability;
    bin.positives += outcome;
    positives += outcome;
    squaredError += (probability - outcome) ** 2;
  }
  const groups = bins.flatMap((bin, index) => bin.count ? [{
    index, count: bin.count, meanProbability: bin.probabilitySum / bin.count,
    observedRate: bin.positives / bin.count,
  }] : []);
  const ece = groups.reduce((sum, g) => sum + g.count * Math.abs(g.meanProbability - g.observedRate), 0) / records.length;
  return { count: records.length, prevalence: positives / records.length, brier: squaredError / records.length, ece, groups };
}

// Same outcomes and ordering, with two different probability scales.
const outcomes = [1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0];
const forecasts = {
  measured: outcomes.map((outcome, i) => ({ outcome, probability: i < 10 ? 0.2 : 0.8 })),
  confident: outcomes.map((outcome, i) => ({ outcome, probability: i < 10 ? 0.05 : 0.95 })),
  baseline: outcomes.map(outcome => ({ outcome, probability: 0.5 })),
};
if (require.main === module) {
  for (const [name, records] of Object.entries(forecasts)) {
    const result = assess(records, 5);
    console.log(name, JSON.stringify(result, (_, value) => typeof value === "number" ? +value.toFixed(4) : value));
  }
  console.log("Fictional observations. Calibration estimates depend on binning and sample size.");
}
module.exports = { assess, forecasts };
