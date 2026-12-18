const { test } = require("node:test");
const assert = require("node:assert/strict");
const { questions, grade } = require("./ethics-model.js");

test("every scenario provides one correct choice and a rationale", () => {
  assert.equal(questions.length, 6);
  questions.forEach((question, index) => {
    assert.ok(question.reason.length > 20);
    assert.equal(question.options.length, 2);
    assert.equal(grade(index, question.correct).correct, true);
    assert.equal(grade(index, 1 - question.correct).correct, false);
  });
});
test("invalid answers are rejected", () => {
  for (const [index, choice] of [[-1, 0], [6, 0], ["length", 0], [0, -1], [0, 2], [0, NaN]]) {
    assert.throws(() => grade(index, choice), RangeError);
  }
});
