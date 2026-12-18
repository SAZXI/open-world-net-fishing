const { test } = require("node:test");
const assert = require("node:assert/strict");
const { planStudy } = require("./study-size.cjs");

test("standard 50% to 60% planning example", () => {
  assert.deepEqual(planStudy({ baseline: 0.5, target: 0.6 }), {
    analyzedPerArm: 388, recruitPerArm: 388, totalRecruit: 776,
  });
  assert.equal(planStudy({ baseline: 0.5, target: 0.6, loss: 0.1 }).totalRecruit, 864);
});
test("smaller effects and greater power require more participants", () => {
  const size = options => planStudy(options).analyzedPerArm;
  assert.ok(size({ baseline: 0.5, target: 0.55 }) > size({ baseline: 0.5, target: 0.6 }));
  assert.ok(size({ baseline: 0.5, target: 0.6, power: 0.9 }) > size({ baseline: 0.5, target: 0.6 }));
  assert.equal(size({ baseline: 0.5, target: 0.6 }), size({ baseline: 0.6, target: 0.5 }));
});
test("reject invalid planning inputs", () => {
  for (const options of [
    { baseline: 0.5, target: 0.5 }, { baseline: 0, target: 0.5 },
    { baseline: NaN, target: 0.5 }, { baseline: 0.5, target: 1 },
    { baseline: 0.5, target: 0.6, loss: 1 }, { baseline: 0.5, target: 0.6, alpha: 0 },
    { baseline: 0.5, target: 0.6, power: 0.5 },
  ]) assert.throws(() => planStudy(options), RangeError);
});
