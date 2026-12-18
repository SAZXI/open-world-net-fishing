const { test } = require("node:test");
const assert = require("node:assert/strict");
const { compare } = require("./blend-capture-review.cjs");
test("the desktop capture is closer to encoded blending", () => {
  const result = compare();
  assert.ok(result.encodedMae < 3);
  assert.ok(result.linearMae > result.encodedMae + 10);
  assert.throws(() => compare([]), RangeError);
});
