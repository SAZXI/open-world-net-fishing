// Descriptive standardization of fictional task success rates by pre-task group.
function validate(groups) {
  if (!groups || typeof groups !== "object" || Array.isArray(groups)) throw new TypeError("Expected groups");
  for (const counts of Object.values(groups)) {
    if (!counts || ![counts.success, counts.total].every(Number.isSafeInteger) ||
        counts.success < 0 || counts.total < counts.success) throw new RangeError("Invalid counts");
  }
}
function crude(groups) {
  validate(groups);
  const totals = Object.values(groups).reduce((a, g) => ({ success: a.success + g.success, total: a.total + g.total }), { success: 0, total: 0 });
  if (!Number.isSafeInteger(totals.total) || !Number.isSafeInteger(totals.success)) throw new RangeError("Counts exceed safe integer range");
  return totals.total ? totals.success / totals.total : null;
}
function standardize(groups, weights) {
  validate(groups);
  if (!weights || typeof weights !== "object" || Array.isArray(weights)) throw new TypeError("Expected weights");
  let weighted = 0, totalWeight = 0;
  for (const [key, weight] of Object.entries(weights)) {
    if (!Number.isFinite(weight) || weight < 0) throw new RangeError("Invalid weight");
    if (weight === 0) continue;
    if (!Object.hasOwn(groups, key) || groups[key].total === 0) throw new RangeError(`No observations for ${key}`);
    weighted += weight * (groups[key].success / groups[key].total);
    totalWeight += weight;
  }
  if (!Number.isFinite(totalWeight) || !Number.isFinite(weighted) || totalWeight <= 0) throw new RangeError("Invalid total weight");
  return weighted / totalWeight;
}
const example = {
  A: { new: { success: 30, total: 100 }, returning: { success: 9, total: 10 } },
  B: { new: { success: 2, total: 10 }, returning: { success: 80, total: 100 } },
};
if (require.main === module) {
  const weights = { new: 1, returning: 1 };
  const percent = n => (100 * n).toFixed(2) + "%";
  for (const [name, groups] of Object.entries(example)) {
    console.log(name, "pooled", percent(crude(groups)), "equal-weight", percent(standardize(groups, weights)));
    for (const [group, counts] of Object.entries(groups)) console.log(`  ${group}: ${counts.success}/${counts.total}`);
  }
  console.log("Fictional descriptive data. Equal weights describe a hypothetical 50:50 population.");
}
module.exports = { crude, standardize, example };
