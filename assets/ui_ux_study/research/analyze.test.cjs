const { test } = require("node:test");
const assert = require("node:assert/strict");
const data = require("./session-data.json");
const { analyze } = require("./analyze.cjs");
const copy = () => structuredClone(data);

test("task rates exclude unobserved sessions and distinguish assistance", () => {
  const { tasks } = analyze(data);
  assert.deepEqual(tasks.market, {
    independent: 3, assisted: 1, failed: 1, not_observed: 1, observed: 5, independentRate: 0.6,
  });
  assert.equal(tasks.collection.independentRate, 0.6);
});
test("issue groups retain traceable evidence and unique participants", () => {
  const study = copy();
  study.observations.push({ ...study.observations[0], id: "O9" });
  const { issues } = analyze(study);
  assert.deepEqual(issues.price.participants, ["P2", "P3", "P4"]);
  assert.deepEqual(issues.price.evidence, ["O1", "O2", "O3", "O9"]);
});
test("invalid references and duplicate records are rejected", () => {
  for (const mutate of [
    s => s.sessions.push(s.sessions[0]),
    s => s.observations.push(s.observations[0]),
    s => { s.observations[0].participant = "P6"; },
    s => { s.sessions[0].outcomes.market = "unknown"; },
    s => { s.observations[0].issue = "missing"; },
  ]) {
    const study = copy();
    mutate(study);
    assert.throws(() => analyze(study));
  }
});
test("no observed sessions yields an undefined rate", () => {
  const study = copy();
  study.sessions.forEach(s => { s.outcomes.market = "not_observed"; });
  study.observations = study.observations.filter(o => o.task !== "market");
  assert.equal(analyze(study).tasks.market.independentRate, null);
});
