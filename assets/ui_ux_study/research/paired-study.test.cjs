const { test } = require("node:test");
const assert = require("node:assert/strict");
const { analyze, example, exactBinomialInterval, differenceInterval } = require("./paired-study.cjs");
test("paired rates and exact discordant-pair test", () => {
  const r = analyze(example);
  assert.equal(r.total, 20);
  assert.equal(r.aRate, 0.5);
  assert.equal(r.bRate, 0.8);
  assert.equal(r.discordant, 10);
  assert.ok(Math.abs(r.exactMcNemarP - 0.109375) < 1e-12);
});
test("no discordance supplies no evidence of a directional difference", () => {
  assert.equal(analyze({ both: 4, aOnly: 0, bOnly: 0, neither: 2 }).exactMcNemarP, 1);
});
test("invalid pairs are rejected", () => {
  assert.throws(() => analyze({ both: 0, aOnly: 0, bOnly: 0, neither: 0 }), RangeError);
  assert.throws(() => analyze({ ...example, aOnly: -1 }), RangeError);
});
test("exact binomial intervals match endpoint formulas and symmetry", () => {
  const zero = exactBinomialInterval(0, 1, 0.05);
  const one = exactBinomialInterval(1, 1, 0.05);
  assert.equal(zero.lower, 0);
  assert.ok(Math.abs(zero.upper - 0.975) < 1e-12);
  assert.ok(Math.abs(one.lower - 0.025) < 1e-12);
  assert.equal(one.upper, 1);
  const a = exactBinomialInterval(3, 20, 0.05);
  const b = exactBinomialInterval(17, 20, 0.05);
  assert.ok(Math.abs(a.lower - (1 - b.upper)) < 1e-12);
  assert.ok(Math.abs(a.upper - (1 - b.lower)) < 1e-12);
});
test("paired difference bounds reverse with design order and reject invalid input", () => {
  const a = differenceInterval({ aOnly: 2, bOnly: 8, total: 20 });
  const b = differenceInterval({ aOnly: 8, bOnly: 2, total: 20 });
  assert.ok(Math.abs(a.lower + b.upper) < 1e-12);
  assert.ok(Math.abs(a.upper + b.lower) < 1e-12);
  assert.ok(a.lower < 0.3 && a.upper > 0.3);
  assert.throws(() => differenceInterval({ aOnly: 8, bOnly: 8, total: 10 }), RangeError);
  assert.throws(() => differenceInterval({ aOnly: 1, bOnly: 1, total: 10 }, 1.5), RangeError);
  assert.throws(() => exactBinomialInterval(1, 10001, 0.05), RangeError);
});
test("conservative interval covers enumerated paired distributions on a probability grid", () => {
  const n = 6;
  const factorial = [1, 1, 2, 6, 24, 120, 720];
  const outcomes = [];
  for (let a = 0; a <= n; a++) for (let b = 0; b <= n - a; b++) {
    const rest = n - a - b;
    outcomes.push({ a, b, rest,
      coefficient: factorial[n] / (factorial[a] * factorial[b] * factorial[rest]),
      interval: differenceInterval({ aOnly: a, bOnly: b, total: n }) });
  }
  for (let ai = 0; ai <= 10; ai++) for (let bi = 0; bi <= 10 - ai; bi++) {
    const pa = ai / 10, pb = bi / 10, pr = Math.max(0, 1 - pa - pb);
    const difference = pb - pa;
    let coverage = 0, totalProbability = 0;
    for (const { a, b, rest, coefficient, interval } of outcomes) {
      const probability = coefficient * pa ** a * pb ** b * pr ** rest;
      totalProbability += probability;
      if (interval.lower <= difference + 1e-12 && interval.upper >= difference - 1e-12)
        coverage += probability;
    }
    assert.ok(Math.abs(totalProbability - 1) < 1e-12);
    assert.ok(coverage >= 0.95 - 1e-12, `coverage ${coverage} at ${pa}, ${pb}`);
  }
});
