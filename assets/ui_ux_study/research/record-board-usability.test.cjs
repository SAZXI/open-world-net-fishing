const test = require("node:test");
const assert = require("node:assert/strict");
const { analyze } = require("./record-board-usability.cjs");
const example = require("./record-board-usability-example.json");
test("reports independent success with missing and withdrawn outcomes visible", () => {
  const result = analyze(example);
  assert.equal(result.threshold.evaluated, 3);
  assert.equal(result.threshold.independentRate, 1 / 3);
  assert.equal(result.personal.medianIndependentSeconds, 18);
  assert.equal(result.scope.counts.withdrawn, 1);
  assert.equal(result.scope.counts.missing, 1);
  assert.equal(result.scope.evaluated, 1);
});
test("does not invent rates or times for unobserved tasks", () => {
  const result = analyze([{ id: "P01", tasks: {} }]);
  assert.equal(result.personal.independentRate, null);
  assert.equal(result.personal.medianIndependentSeconds, null);
});
test("rejects duplicate codes and invalid observations", () => {
  assert.throws(() => analyze([example[0], example[0]]), RangeError);
  assert.throws(() => analyze([{ id: "P01", tasks: { personal: { outcome: "unknown" } } }]), RangeError);
  assert.throws(() => analyze([{ id: "P01", tasks: { personal: { outcome: "independent", seconds: -1 } } }]), RangeError);
});
