const { test } = require("node:test");
const assert = require("node:assert/strict");
const { composite, compositeLinear, review, minimumOpacity, contrastEnvelope } = require("./scrim-model.js");
test("compositing preserves endpoints and rounds encoded channels", () => {
  assert.equal(composite("#000", "#fff", 0), "#ffffff");
  assert.equal(composite("#000", "#fff", 1), "#000000");
  assert.equal(composite("#000", "#fff", 0.5), "#808080");
  assert.throws(() => composite("#000", "#fff", 1.1), RangeError);
});
test("minimum opacity checks unrounded contrast across every sample", () => {
  const step = minimumOpacity("#fff", "#000", ["#000", "#fff"]);
  assert.equal(step, 137);
  assert.equal(review("#fff", "#000", ["#000", "#fff"], (step - 1) / 255).passes, false);
  assert.equal(review("#fff", "#000", ["#000", "#fff"], step / 255).passes, true);
});
test("an impossible pair returns no solution", () => {
  assert.equal(minimumOpacity("#000", "#000", ["#000"]), null);
  assert.throws(() => review("#fff", "#000", [], 0), RangeError);
});
test("the luminance envelope bounds all sampled backdrop contrasts", () => {
  for (const [text, panel, alpha] of [["#fff", "#102432", 0.88], ["#19140a", "#d69a30", 0.95], ["#777", "#888", 0.2]]) {
    const { lowerBound } = contrastEnvelope(text, panel, alpha);
    for (const bg of ["#000", "#fff", "#123456", "#ff00ff", "#777777", "#00ff00"]) {
      assert.ok(review(text, panel, [bg], alpha).worst + 1e-10 >= lowerBound);
    }
  }
  assert.equal(contrastEnvelope("#777", "#888", 0.2).lowerBound, 1);
});
test("linear-light blending differs from encoded sRGB blending", () => {
  assert.equal(compositeLinear("#000", "#fff", 0), "#ffffff");
  assert.equal(compositeLinear("#000", "#fff", 1), "#000000");
  assert.equal(compositeLinear("#000", "#fff", 0.5), "#bcbcbc");
  assert.equal(minimumOpacity("#fff", "#000", ["#fff"], 4.5, "linear"), 209);
  assert.throws(() => review("#fff", "#000", ["#fff"], 0.5, 4.5, "unknown"), RangeError);
});
test("linear-light envelope bounds sampled backdrops", () => {
  const bound = contrastEnvelope("#fff", "#18202c", 0.88, "linear").lowerBound;
  for (const bg of ["#000", "#fff", "#16465c", "#ff00ff"]) {
    assert.ok(review("#fff", "#18202c", [bg], 0.88, 4.5, "linear").worst >= bound);
  }
});
