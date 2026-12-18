// Compare independent binary issue labels on the same observations.
function agreement(first, second) {
  if (!Array.isArray(first) || !Array.isArray(second) ||
      first.length !== second.length || first.length === 0 ||
      ![...first, ...second].every(value => typeof value === "boolean")) {
    throw new TypeError("Provide equally sized, nonempty boolean arrays.");
  }
  let bothYes = 0, firstOnly = 0, secondOnly = 0, bothNo = 0;
  first.forEach((yes, i) => {
    if (yes && second[i]) bothYes++;
    else if (yes) firstOnly++;
    else if (second[i]) secondOnly++;
    else bothNo++;
  });
  const n = first.length;
  const observed = (bothYes + bothNo) / n;
  const firstRate = (bothYes + firstOnly) / n;
  const secondRate = (bothYes + secondOnly) / n;
  const expected = firstRate * secondRate + (1 - firstRate) * (1 - secondRate);
  return {
    n, bothYes, firstOnly, secondOnly, bothNo, observed, expected,
    kappa: expected === 1 ? null : (observed - expected) / (1 - expected),
  };
}

// Hypothetical independent coding of the eight fictional study observations.
const exercise = {
  ids: ["O1", "O2", "O3", "O4", "O5", "O6", "O7", "O8"],
  price: [[true, true, true, false, false, false, false, false],
          [true, true, false, false, false, false, false, false]],
  filters: [[false, false, false, true, true, true, false, false],
            [false, false, false, true, true, false, false, false]],
  recovery: [[false, false, false, false, false, false, true, true],
             [false, false, false, false, false, false, true, true]],
};

if (require.main === module) {
  for (const label of ["price", "filters", "recovery"]) {
    const [first, second] = exercise[label];
    console.log(label, agreement(first, second));
    console.log("Discuss:", exercise.ids.filter((_, i) => first[i] !== second[i]));
  }
}
module.exports = { agreement, exercise };
