const test = require("node:test");
const assert = require("node:assert/strict");
const { AimFeedback, RATE } = require("./aim-feedback.js");
const near = (a, b) => assert.ok(Math.abs(a - b) < 1e-9, a + " != " + b);

test("first visible frame starts at the target and hiding resets interpolation", () => {
  const ring = new AimFeedback();
  near(ring.update([5, 8], 3, "water", 1 / 60), 0);
  ring.hide();
  near(ring.update([30, 2], 5, "invalid", 1 / 60), 0);
  assert.deepEqual(ring.position, [30, 2]);
});
test("step response follows the exponential at different frame rates", () => {
  for (const fps of [30, 60, 120]) {
    const ring = new AimFeedback();
    ring.update([0, 0], 2, "water", 0);
    for (let i = 0; i < fps / 2; i++) ring.update([10, 0], 4, "snapped", 1 / fps);
    near(ring.position[0], 10 * (1 - Math.exp(-RATE * .5)));
    near(ring.radius, 4 - 2 * Math.exp(-RATE * .5));
  }
});
test("state and target change immediately while the ring moves gradually", () => {
  const ring = new AimFeedback();
  ring.update([0, 0], 2, "water", 0);
  const error = ring.update([10, 0], 2, "invalid", 1 / 60);
  assert.equal(ring.state, "invalid");
  assert.deepEqual(ring.target, [10, 0]);
  assert.ok(error > 0 && error < 10);
});
test("invalid samples leave the previous state intact", () => {
  const ring = new AimFeedback();
  ring.update([1, 2], 3, "water", 0);
  for (const args of [[[NaN, 0], 2, "water", 1], [[0, 0], 0, "water", 1],
    [[0, 0], 2, "water", -1], [[0, 0], 2, "other", 1]]) {
    assert.throws(() => ring.update(...args));
  }
  assert.deepEqual(ring.position, [1, 2]);
});
