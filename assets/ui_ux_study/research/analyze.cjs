const data = require("./session-data.json");
const outcomes = ["independent", "assisted", "failed", "not_observed"];

function analyze(study) {
  const tasks = Object.keys(study.tasks);
  const issues = Object.keys(study.issues);
  const participants = new Map();
  const result = Object.fromEntries(tasks.map(task => [
    task, Object.fromEntries(outcomes.map(outcome => [outcome, 0])),
  ]));
  for (const session of study.sessions) {
    if (participants.has(session.id)) throw new Error("Duplicate participant");
    participants.set(session.id, session);
    for (const task of tasks) {
      const outcome = session.outcomes[task];
      if (!outcomes.includes(outcome)) throw new Error("Invalid outcome");
      result[task][outcome]++;
    }
  }
  const grouped = Object.fromEntries(issues.map(issue => [issue, { participants: new Set(), evidence: [] }]));
  const ids = new Set();
  for (const observation of study.observations) {
    const { id, participant, task, issue, evidence } = observation;
    const session = participants.get(participant);
    if (ids.has(id) || !session || !tasks.includes(task) || !issues.includes(issue) ||
        session.outcomes[task] === "not_observed" || !evidence) throw new Error("Invalid observation");
    ids.add(id);
    grouped[issue].participants.add(participant);
    grouped[issue].evidence.push(id);
  }
  return {
    tasks: Object.fromEntries(Object.entries(result).map(([task, counts]) => {
      const observed = counts.independent + counts.assisted + counts.failed;
      return [task, { ...counts, observed, independentRate: observed ? counts.independent / observed : null }];
    })),
    issues: Object.fromEntries(Object.entries(grouped).map(([issue, group]) => [
      issue, { participants: [...group.participants].sort(), evidence: group.evidence },
    ])),
  };
}
if (require.main === module) {
  console.log("Fictional study. Rates describe observed sessions only.");
  console.log(JSON.stringify(analyze(data), null, 2));
}
module.exports = { analyze };
