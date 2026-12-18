const fs = require("node:fs");
const tasks = ["personal", "threshold", "refresh", "scope"];
const outcomes = ["independent", "assisted", "failed", "missing", "withdrawn"];
function analyze(records) {
  if (!Array.isArray(records)) throw new TypeError("Expected participant records");
  const seen = new Set();
  const totals = Object.fromEntries(tasks.map(task => [task, {
    counts: Object.fromEntries(outcomes.map(outcome => [outcome, 0])), times: []
  }]));
  for (const record of records) {
    if (!record || !/^P\d{2,}$/.test(record.id) || seen.has(record.id) || !record.tasks || typeof record.tasks !== "object") {
      throw new RangeError("Use unique participant codes and a tasks object");
    }
    seen.add(record.id);
    for (const task of tasks) {
      const observation = record.tasks[task] || { outcome: "missing" };
      if (!outcomes.includes(observation.outcome)) throw new RangeError("Unknown outcome");
      if (observation.seconds != null && (!Number.isFinite(observation.seconds) || observation.seconds < 0)) {
        throw new RangeError("Invalid duration");
      }
      totals[task].counts[observation.outcome]++;
      if (observation.outcome === "independent" && observation.seconds != null) totals[task].times.push(observation.seconds);
    }
  }
  return Object.fromEntries(tasks.map(task => {
    const { counts, times } = totals[task];
    const evaluated = counts.independent + counts.assisted + counts.failed;
    times.sort((a, b) => a - b);
    const mid = Math.floor(times.length / 2);
    const median = !times.length ? null : times.length % 2 ? times[mid] : (times[mid - 1] + times[mid]) / 2;
    return [task, { counts, evaluated, independentRate: evaluated ? counts.independent / evaluated : null,
      timedIndependent: times.length, medianIndependentSeconds: median }];
  }));
}
if (require.main === module) {
  if (!process.argv[2]) {
    console.error("Usage: node record-board-usability.cjs <records.json>");
    process.exitCode = 1;
  } else {
    try { console.log(JSON.stringify(analyze(JSON.parse(fs.readFileSync(process.argv[2], "utf8"))), null, 2)); }
    catch (error) { console.error(error.message); process.exitCode = 1; }
  }
}
module.exports = { analyze, tasks, outcomes };
