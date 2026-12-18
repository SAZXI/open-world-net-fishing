// Fictional expected counts. Within each experience group, exposure is assumed
// independent of potential outcomes. The observed data alone cannot prove this.
const strata = [
  { name: 'new', weight: .5, exposed: 20, exposedSuccess: 8, unexposed: 80, unexposedSuccess: 24 },
  { name: 'experienced', weight: .5, exposed: 80, exposedSuccess: 80, unexposed: 20, unexposedSuccess: 18 },
];
function estimate(rows) {
  const names = new Set();
  let weight = 0, e = 0, es = 0, u = 0, us = 0, adjustedE = 0, adjustedU = 0;
  for (const r of rows) {
    if (!r.name || names.has(r.name) || !Number.isFinite(r.weight) || r.weight < 0 ||
        ![r.exposed, r.exposedSuccess, r.unexposed, r.unexposedSuccess].every(Number.isFinite) ||
        r.exposed <= 0 || r.unexposed <= 0 || r.exposedSuccess < 0 || r.exposedSuccess > r.exposed ||
        r.unexposedSuccess < 0 || r.unexposedSuccess > r.unexposed) throw new Error('Invalid stratum or missing overlap');
    names.add(r.name); weight += r.weight;
    e += r.exposed; es += r.exposedSuccess; u += r.unexposed; us += r.unexposedSuccess;
    adjustedE += r.weight * r.exposedSuccess / r.exposed;
    adjustedU += r.weight * r.unexposedSuccess / r.unexposed;
  }
  if (Math.abs(weight - 1) > 1e-9) throw new Error('Target weights must sum to one');
  return { crude: es / e - us / u, standardized: adjustedE - adjustedU, adjustedE, adjustedU };
}
// Independent fair assignment X and skill U. Completion C is X OR U.
// Outcome Y is U, so assignment has no effect on Y in this model.
function collider() {
  const cells = [];
  for (const x of [0, 1]) for (const u of [0, 1]) cells.push({ x, u, c: Boolean(x || u), y: u, weight: .25 });
  function mean(x, selected) {
    const subset = cells.filter(c => c.x === x && (!selected || c.c));
    return subset.reduce((n, c) => n + c.weight * c.y, 0) / subset.reduce((n, c) => n + c.weight, 0);
  }
  return { cells, fullDifference: mean(1, false) - mean(0, false), selectedDifference: mean(1, true) - mean(0, true) };
}
if (require.main === module) console.log(JSON.stringify({ selfSelection: estimate(strata), collider: collider() }, null, 2));
module.exports = { strata, estimate, collider };
