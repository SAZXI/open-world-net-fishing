// NASA-TLX scoring practice. Performance is coded from good (0) to poor (100).
const dimensions = ["mental", "physical", "temporal", "performance", "effort", "frustration"];

function validateRatings(ratings) {
  if (!ratings || typeof ratings !== "object" ||
      Object.keys(ratings).length !== dimensions.length ||
      !dimensions.every(d => Object.hasOwn(ratings, d) && Number.isFinite(ratings[d]) &&
        ratings[d] >= 0 && ratings[d] <= 100)) {
    throw new RangeError("Supply all six ratings from 0 to 100.");
  }
}

function rawScore(ratings) {
  validateRatings(ratings);
  return dimensions.reduce((sum, d) => sum + ratings[d], 0) / dimensions.length;
}

function weightedScore(ratings, comparisons) {
  validateRatings(ratings);
  if (!Array.isArray(comparisons) || comparisons.length !== 15)
    throw new RangeError("Supply all 15 pair comparisons.");
  const seen = new Set(), weights = Object.fromEntries(dimensions.map(d => [d, 0]));
  for (const pair of comparisons) {
    if (!pair || !Array.isArray(pair.dimensions) || pair.dimensions.length !== 2 ||
        pair.dimensions[0] === pair.dimensions[1] ||
        !pair.dimensions.every(d => dimensions.includes(d)) ||
        !pair.dimensions.includes(pair.choice)) throw new RangeError("Invalid comparison.");
    const key = [...pair.dimensions].sort().join("|");
    if (seen.has(key)) throw new RangeError("Duplicate comparison.");
    seen.add(key);
    weights[pair.choice]++;
  }
  return { weights, score: dimensions.reduce((sum, d) => sum + ratings[d] * weights[d], 0) / 15 };
}

// One row per participant, with null for an uncollected rating set.
function comparePaired(rows) {
  if (!Array.isArray(rows)) throw new TypeError("Expected participant rows.");
  const seen = new Set(), pairs = [];
  let missingA = 0, missingB = 0;
  for (const row of rows) {
    if (!row || typeof row.participant !== "string" || !row.participant ||
        seen.has(row.participant) || !["AB", "BA"].includes(row.order))
      throw new RangeError("Use unique study tokens and AB or BA order.");
    seen.add(row.participant);
    if (row.A === null) missingA++; else validateRatings(row.A);
    if (row.B === null) missingB++; else validateRatings(row.B);
    if (row.A !== null && row.B !== null) {
      pairs.push({
        order: row.order,
        score: rawScore(row.B) - rawScore(row.A),
        dimensions: Object.fromEntries(dimensions.map(d => [d, row.B[d] - row.A[d]])),
      });
    }
  }
  function means(group) {
    const mean = fn => group.length ? group.reduce((sum, p) => sum + fn(p), 0) / group.length : null;
    return {
      n: group.length, score: mean(p => p.score),
      dimensions: Object.fromEntries(dimensions.map(d => [d, mean(p => p.dimensions[d])])),
    };
  }
  return {
    enrolled: rows.length, missingA, missingB, complete: pairs.length,
    overall: means(pairs),
    byOrder: Object.fromEntries(["AB", "BA"].map(order => [order, means(pairs.filter(p => p.order === order))])),
  };
}

module.exports = { dimensions, rawScore, weightedScore, comparePaired };
if (require.main === module) {
  const compact = { mental: 70, physical: 15, temporal: 55, performance: 35, effort: 65, frustration: 45 };
  const expanded = { mental: 40, physical: 20, temporal: 40, performance: 25, effort: 45, frustration: 25 };
  console.log("Fictional raw scores", { compact: rawScore(compact), expanded: rawScore(expanded) });
  console.log("Fictional paired comparison, B minus A", JSON.stringify(comparePaired([
    { participant: "p1", order: "AB", A: compact, B: expanded },
    { participant: "p2", order: "BA", A: compact, B: expanded },
    { participant: "p3", order: "AB", A: compact, B: null },
  ]), null, 2));
}
