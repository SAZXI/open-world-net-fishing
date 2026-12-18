const icons = ["sell", "book", "settings"];

// Responses are coded by a researcher after collecting the participant's words.
function summarize(rows) {
  const groups = new Map();
  for (const row of rows) {
    if (!icons.includes(row.icon) || typeof row.variant !== "string" || !row.variant ||
        !["recognition", "finding"].includes(row.task) ||
        !(icons.includes(row.response) || row.response === "other" || row.response === "none")) {
      throw new TypeError("Invalid coded observation");
    }
    const key = JSON.stringify([row.variant, row.icon, row.task]);
    if (!groups.has(key)) groups.set(key, { variant: row.variant, icon: row.icon, task: row.task,
      total: 0, correct: 0, responses: {} });
    const group = groups.get(key);
    group.total++;
    if (row.response === row.icon) group.correct++;
    group.responses[row.response] = (group.responses[row.response] || 0) + 1;
  }
  return [...groups.values()].map(g => ({ ...g, rate: g.correct / g.total }));
}

// Fictional observations. Finding tasks record the first action chosen in context.
const example = [
  ["A", "sell", "recognition", "sell"], ["A", "sell", "recognition", "book"],
  ["A", "sell", "recognition", "other"], ["A", "sell", "finding", "sell"],
  ["A", "sell", "finding", "sell"], ["A", "sell", "finding", "none"],
  ["B", "sell", "recognition", "sell"], ["B", "sell", "recognition", "sell"],
  ["B", "sell", "recognition", "other"], ["B", "sell", "finding", "sell"],
  ["B", "sell", "finding", "sell"], ["B", "sell", "finding", "sell"],
].map(([variant, icon, task, response]) => ({ variant, icon, task, response }));

if (require.main === module) console.table(summarize(example).map(g => ({ ...g, responses: JSON.stringify(g.responses) })));
module.exports = { summarize, example };
