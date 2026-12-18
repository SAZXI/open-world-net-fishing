// Evaluate one query using explicit, fictional relevance judgments.
function reviewRanking(judgments, rankedIds, k = 3) {
  if (!judgments || typeof judgments !== "object" || Array.isArray(judgments) ||
      !Array.isArray(rankedIds) || !Number.isSafeInteger(k) || k < 1) {
    throw new RangeError("Provide judgments, ranked IDs and a positive cutoff.");
  }
  const grades = Object.values(judgments);
  if (!grades.length || !grades.every(r => Number.isInteger(r) && r >= 0 && r <= 3) ||
      new Set(rankedIds).size !== rankedIds.length ||
      !rankedIds.every(id => typeof id === "string" && Object.hasOwn(judgments, id))) {
    throw new RangeError("Every ranked ID needs a unique, explicit grade from 0 to 3.");
  }
  const actual = rankedIds.slice(0, k).map(id => judgments[id]);
  const ideal = [...grades].sort((a, b) => b - a).slice(0, k);
  const dcg = list => list.reduce((n, grade, i) => n + (2 ** grade - 1) / Math.log2(i + 2), 0);
  const idealGain = dcg(ideal);
  const relevantExists = grades.some(r => r > 0);
  const first = actual.findIndex(r => r > 0);
  return {
    ndcg: idealGain ? dcg(actual) / idealGain : null,
    reciprocalRank: relevantExists ? (first < 0 ? 0 : 1 / (first + 1)) : null,
  };
}
const judgments = { a: 3, b: 1, c: 0, d: 2 };
if (require.main === module) {
  console.log("Fictional query judgments", judgments);
  console.log("Ranking A", reviewRanking(judgments, ["b", "c", "a"], 3));
  console.log("Ranking B", reviewRanking(judgments, ["a", "d", "b"], 3));
}
module.exports = { reviewRanking };
