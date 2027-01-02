const assert = require("node:assert/strict");
const study = require("./fishnett-design.js");
let calls = 0;
const canvas = new Proxy({}, {
  get(target, key) {
    if (key in target) return target[key];
    return (...args) => {
      calls++;
      for (const value of args) {
        if (typeof value === "number") assert.ok(Number.isFinite(value), String(key));
      }
      if (key === "ellipse") {
        assert.ok(args[2] > 0 && args[3] > 0, "ellipse radii must be positive");
      }
    };
  }
});
for (const kind of ["splash", "mutation", "wake", "event"]) {
  for (const background of ["day", "night"]) {
    for (const gray of [false, true]) {
      for (const treatment of [false, true]) {
        for (let frame = 0; frame <= 120; frame++) {
          study.draw(canvas, kind, frame / 120, treatment, background, gray);
        }
      }
    }
  }
}
assert.ok(calls > 1000);
assert.equal(study.phase(-1, 0, 1), 0);
assert.equal(study.phase(2, 0, 1), 1);
assert.equal(study.out(0.5), 0.875);
console.log("Fishnett design sketches passed", calls, "canvas calls");
