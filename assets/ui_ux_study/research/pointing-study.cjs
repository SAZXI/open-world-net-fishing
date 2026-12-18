function difficulty(distance, width) {
  if (!Number.isFinite(distance) || distance < 0 || !Number.isFinite(width) || width <= 0) {
    throw new RangeError('Distance must be nonnegative and width must be positive.');
  }
  const ratio = distance / width;
  if (!Number.isFinite(ratio)) throw new RangeError('Distance to width ratio is too large.');
  return Math.log2(1 + ratio);
}
// Signed endpoint offsets projected onto the movement axis, in one unit.
function effectiveWidth(offsets) {
  if (!Array.isArray(offsets) || offsets.length < 2 || !offsets.every(Number.isFinite)) {
    throw new RangeError('Provide at least two finite endpoint offsets.');
  }
  const meanOffset = offsets.reduce((sum, x) => sum + x / offsets.length, 0);
  const variance = offsets.reduce((sum, x) => sum + (x - meanOffset) ** 2 / (offsets.length - 1), 0);
  const width = 4.133 * Math.sqrt(variance);
  if (!Number.isFinite(width)) throw new RangeError('Endpoint spread is too large.');
  return { meanOffset, width };
}
function analyze(conditions) {
  if (!Array.isArray(conditions) || conditions.length < 2) throw new RangeError('Provide at least two conditions.');
  const rows = conditions.map(({ distance, width, trials }) => {
    const id = difficulty(distance, width);
    if (!Array.isArray(trials) || !trials.length || trials.some(t => !t || !Number.isFinite(t.ms) || t.ms <= 0 || typeof t.hit !== 'boolean')) {
      throw new RangeError('Each condition needs positive times and boolean hit outcomes.');
    }
    const meanMs = trials.reduce((sum, t) => sum + t.ms / trials.length, 0);
    return { distance, width, id, meanMs, count: trials.length, misses: trials.filter(t => !t.hit).length };
  });
  const meanX = rows.reduce((sum, r) => sum + r.id / rows.length, 0);
  const meanY = rows.reduce((sum, r) => sum + r.meanMs / rows.length, 0);
  const xx = rows.reduce((sum, r) => sum + (r.id - meanX) ** 2, 0);
  if (xx === 0) throw new RangeError('Conditions need distinct difficulty values.');
  const slope = rows.reduce((sum, r) => sum + (r.id - meanX) * (r.meanMs - meanY), 0) / xx;
  const intercept = meanY - slope * meanX;
  return { rows: rows.map(r => ({ ...r, fittedMs: intercept + slope * r.id })), intercept, slope };
}
module.exports = { difficulty, effectiveWidth, analyze };
if (require.main === module) {
  const conditions = [
    [240, 12, [610, 580, 640, 600], [true, false, true, true]],
    [240, 24, [510, 530, 500, 520], [true, true, false, true]],
    [240, 48, [420, 440, 430, 410], [true, true, true, true]],
    [240, 96, [360, 350, 370, 340], [true, true, true, true]],
  ].map(([distance, width, times, hits]) => ({ distance, width, trials: times.map((ms, i) => ({ ms, hit: hits[i] })) }));
  console.table(analyze(conditions).rows);
  const { intercept, slope } = analyze(conditions);
  console.log(`Descriptive fit: ${intercept.toFixed(1)} ms + ${slope.toFixed(1)} ms/bit`);
  console.log('Example endpoint spread:', effectiveWidth([-3, -1, 0, 1, 3]));
}
