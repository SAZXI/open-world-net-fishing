// Fictional, one-submission-per-attempt study. IDs are short-lived random tokens.
const stages = ["start", "select", "submit", "success"];
const kinds = new Set([...stages, "failure"]);

function reviewFunnel(enrollment, events) {
  if (!Array.isArray(enrollment) || !Array.isArray(events)) throw new TypeError("Expected arrays");
  const attempts = new Map();
  for (const id of enrollment) {
    if (typeof id !== "string" || !/^[a-z0-9-]{1,64}$/.test(id) || attempts.has(id))
      throw new Error("Invalid or duplicate enrollment token");
    attempts.set(id, { events: new Map(), invalid: false });
  }
  let rejected = 0, duplicates = 0;
  for (const e of events) {
    if (!e || typeof e !== "object" || Array.isArray(e) ||
        Object.keys(e).some(k => !["attempt", "seq", "kind"].includes(k)) ||
        !Number.isSafeInteger(e.seq) || e.seq < 0 || !kinds.has(e.kind) ||
        !attempts.has(e.attempt)) {
      rejected++;
      continue;
    }
    const a = attempts.get(e.attempt);
    if (a.events.has(e.seq)) {
      if (a.events.get(e.seq) === e.kind) duplicates++;
      else a.invalid = true;
    } else a.events.set(e.seq, e.kind);
  }
  const counts = Object.fromEntries(stages.map(s => [s, 0]));
  let failures = 0, incomplete = 0, quarantined = 0;
  for (const a of attempts.values()) {
    const ordered = [...a.events].sort((x, y) => x[0] - y[0]);
    // Sequence numbers start at zero and advance once per emitted event.
    let expected = 0;
    for (const [seq, kind] of ordered) {
      const permitted = expected < 3 ? kind === stages[expected]
        : expected === 3 && (kind === "success" || kind === "failure");
      if (seq !== expected || !permitted) { a.invalid = true; break; }
      expected++;
    }
    if (a.invalid) { quarantined++; continue; }
    for (let i = 0; i < Math.min(expected, 3); i++) counts[stages[i]]++;
    if (expected === 4 && ordered[3][1] === "success") counts.success++;
    else if (expected === 4) failures++;
    else incomplete++;
  }
  return { enrolled: attempts.size, counts, failures, incomplete, quarantined, rejected, duplicates };
}

module.exports = { reviewFunnel };
if (require.main === module) {
  const enrollment = ["a", "b", "c", "d", "e"];
  const events = [
    ...["start", "select", "submit", "success"].map((kind, seq) => ({ attempt: "a", seq, kind })),
    ...["start", "select", "submit", "failure"].map((kind, seq) => ({ attempt: "b", seq, kind })),
    { attempt: "c", seq: 0, kind: "start" },
    { attempt: "d", seq: 0, kind: "start" },
    { attempt: "d", seq: 2, kind: "success" },
    { attempt: "a", seq: 3, kind: "success" }
  ];
  console.log(JSON.stringify(reviewFunnel(enrollment, events), null, 2));
}
