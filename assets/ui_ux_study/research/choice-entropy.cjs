// Information-theory exercise. Bits are not a calibrated human response time.
function entropy(weights) {
  if (!Array.isArray(weights) || !weights.length ||
      !weights.every(n => Number.isFinite(n) && n >= 0)) throw new RangeError("Invalid weights.");
  const total = weights.reduce((a, b) => a + b, 0);
  if (!Number.isFinite(total) || total <= 0) throw new RangeError("Weights need a positive finite total.");
  return weights.reduce((h, w) => {
    if (!w) return h;
    const p = w / total;
    if (p === 0) return h;
    return h - p * Math.log2(p);
  }, 0);
}
function reviewGrouping(weights, groups) {
  const flat = entropy(weights);
  if (!Array.isArray(groups) || !groups.length || groups.some(g => !Array.isArray(g) || !g.length)) {
    throw new RangeError("Use nonempty groups.");
  }
  const indices = groups.flat();
  if (indices.length !== weights.length || new Set(indices).size !== weights.length ||
      !indices.every(i => Number.isInteger(i) && i >= 0 && i < weights.length)) {
    throw new RangeError("Groups must partition the choices.");
  }
  const total = weights.reduce((a, b) => a + b, 0);
  const groupWeights = groups.map(g => g.reduce((n, i) => n + weights[i], 0));
  const groupBits = entropy(groupWeights);
  const withinBits = groups.reduce((n, g, i) => groupWeights[i]
    ? n + groupWeights[i] / total * entropy(g.map(j => weights[j])) : n, 0);
  return { flat, groupBits, withinBits, combined: groupBits + withinBits };
}
if (require.main === module) {
  console.log("Fictional menu choices, measured in bits.");
  console.log(reviewGrouping([40, 30, 20, 10], [[0, 1], [2, 3]]));
}
module.exports = { entropy, reviewGrouping };
