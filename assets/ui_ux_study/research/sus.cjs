// Score standard 10-item SUS responses. This exercise does not include item wording.
function score(items) {
  if (!Array.isArray(items) || items.length !== 10 ||
      Array.from(items).some(x => x !== null && (!Number.isInteger(x) || x < 1 || x > 5))) {
    throw new RangeError("Provide ten responses from 1 to 5, or null for missing.");
  }
  let points = 0, missing = 0;
  items.forEach((response, index) => {
    if (response === null) { missing++; return; }
    points += index % 2 === 0 ? response - 1 : 5 - response;
  });
  return { complete: missing === 0, missing, score: missing ? null : points * 2.5,
    bounds: [points * 2.5, (points + 4 * missing) * 2.5] };
}
function summarize(responses) {
  if (!Array.isArray(responses) || !responses.length) throw new RangeError("Provide at least one participant.");
  const scored = Array.from(responses, score);
  const complete = scored.filter(row => row.complete).map(row => row.score);
  const mean = complete.length ? complete.reduce((a, b) => a + b, 0) / complete.length : null;
  const sd = complete.length > 1
    ? Math.sqrt(complete.reduce((sum, x) => sum + (x - mean) ** 2, 0) / (complete.length - 1))
    : null;
  const bounds = [0, 1].map(i => scored.reduce((sum, row) => sum + row.bounds[i], 0) / scored.length);
  return { participants: scored.length, complete: complete.length, mean, sd, allParticipantBounds: bounds };
}
const example = [
  [5,1,5,2,4,2,5,1,4,1],
  [4,2,4,2,4,3,4,2,4,2],
  [3,3,4,3,3,3,4,3,3,3],
  [4,2,4,null,4,2,4,2,4,2],
  Array(10).fill(null),
];
if (require.main === module) {
  console.log("Fictional SUS responses. Scores range from 0 to 100, not percent.");
  console.log(example.map(score));
  console.log(summarize(example));
}
module.exports = { score, summarize, example };
