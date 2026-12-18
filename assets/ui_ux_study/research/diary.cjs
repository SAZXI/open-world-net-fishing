// Fictional longitudinal study. Missing entries and zero attempts are distinct.
const example = {
  participants: ["A", "B", "C", "D"],
  days: [1, 2, 3],
  entries: [
    { participant: "A", day: 1, attempts: 10, success: 5 },
    { participant: "A", day: 2, attempts: 8, success: 6 },
    { participant: "A", day: 3, attempts: 10, success: 8 },
    { participant: "B", day: 1, attempts: 2, success: 2 },
    { participant: "B", day: 3, attempts: 2, success: 1 },
    { participant: "C", day: 1, attempts: 0, success: 0 },
    { participant: "C", day: 2, attempts: 3, success: 2 },
  ],
};
function summarizeDiary({ participants, days, entries }, firstDay, lastDay) {
  if (!Array.isArray(participants) || !participants.length ||
      !participants.every(p => typeof p === "string" && p.length) ||
      new Set(participants).size !== participants.length ||
      !Array.isArray(days) || !days.length || !days.every(Number.isSafeInteger) ||
      new Set(days).size !== days.length || !days.includes(firstDay) ||
      !days.includes(lastDay) || firstDay === lastDay || !Array.isArray(entries)) {
    throw new RangeError("Use unique participants and days with two distinct comparison days.");
  }
  const records = new Map(participants.map(p => [p, new Map()]));
  for (const entry of entries) {
    if (!entry || !records.has(entry.participant) || !days.includes(entry.day) ||
        ![entry.attempts, entry.success].every(n => Number.isSafeInteger(n) && n >= 0) ||
        entry.success > entry.attempts || records.get(entry.participant).has(entry.day)) {
      throw new RangeError("Invalid or duplicate diary entry.");
    }
    records.get(entry.participant).set(entry.day, entry);
  }
  const byDay = days.map(day => {
    const rows = [...records.values()].map(r => r.get(day)).filter(Boolean);
    const attempts = rows.reduce((n, r) => n + r.attempts, 0);
    const success = rows.reduce((n, r) => n + r.success, 0);
    const active = rows.filter(r => r.attempts > 0);
    return {
      day, responses: rows.length, missing: participants.length - rows.length,
      zeroAttempts: rows.length - active.length, attempts, success,
      pooledRate: attempts ? success / attempts : null,
      meanParticipantRate: active.length
        ? active.reduce((n, r) => n + r.success / r.attempts, 0) / active.length : null,
    };
  });
  const changes = [];
  for (const [participant, rows] of records) {
    const a = rows.get(firstDay), b = rows.get(lastDay);
    if (a?.attempts > 0 && b?.attempts > 0) {
      changes.push({ participant, change: b.success / b.attempts - a.success / a.attempts });
    }
  }
  return {
    byDay, changes,
    meanPairedChange: changes.length ? changes.reduce((n, r) => n + r.change, 0) / changes.length : null,
  };
}
if (require.main === module) {
  console.log("Fictional diary study, changes expressed as proportions.");
  console.log(JSON.stringify(summarizeDiary(example, 1, 3), null, 2));
}
module.exports = { summarizeDiary, example };
