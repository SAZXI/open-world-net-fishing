// Compare time to success by a fixed horizon without assuming early censoring is random.
function summarizeTime(attempts, horizon) {
  if (!Array.isArray(attempts) || !attempts.length || !Number.isFinite(horizon) || horizon <= 0) {
    throw new RangeError("Provide attempts and a positive finite horizon.");
  }
  let lower = 0, upper = 0, successes = 0, unknown = 0;
  const successfulTimes = [];
  for (const { outcome, time } of attempts) {
    if (!["success", "failure", "abandoned", "censored"].includes(outcome) ||
        !Number.isFinite(time) || time < 0) throw new RangeError("Invalid attempt.");
    if (outcome === "success" && time <= horizon) {
      successes++;
      successfulTimes.push(time);
      lower += time;
      upper += time;
    } else if (outcome === "censored" && time < horizon) {
      unknown++;
      lower += time;
      upper += horizon;
    } else {
      // No success by the horizon, including a terminal failure or abandonment.
      lower += horizon;
      upper += horizon;
    }
  }
  successfulTimes.sort((a, b) => a - b);
  const n = successfulTimes.length;
  const median = n ? (successfulTimes[Math.floor((n - 1) / 2)] + successfulTimes[Math.floor(n / 2)]) / 2 : null;
  return {
    n: attempts.length, successes, unknown, successfulMedian: median,
    successBounds: [successes / attempts.length, (successes + unknown) / attempts.length],
    cappedTimeBounds: [lower / attempts.length, upper / attempts.length],
  };
}

const example = {
  A: [{outcome:"success",time:10},{outcome:"success",time:12},{outcome:"success",time:14},
      {outcome:"success",time:16},{outcome:"failure",time:30},{outcome:"abandoned",time:8}],
  B: [{outcome:"success",time:6},{outcome:"success",time:8},{outcome:"failure",time:30},
      {outcome:"failure",time:25},{outcome:"abandoned",time:5},{outcome:"censored",time:20}],
};
if (require.main === module) {
  const horizon = process.argv[2] === undefined ? 30 : Number(process.argv[2]);
  if (!Number.isFinite(horizon) || horizon <= 0) {
    console.error("Provide a positive finite horizon in seconds.");
    process.exitCode = 1;
  } else {
    console.log(`Horizon: ${horizon} seconds`);
    for (const [name, attempts] of Object.entries(example)) {
      console.log(name, summarizeTime(attempts, horizon));
    }
  }
}
module.exports = { summarizeTime, example };
