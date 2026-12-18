(function (root, factory) {
  const api = factory(typeof module === "object" && module.exports ? require("./color-model.js") : root.ColorModel);
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.ScrimModel = api;
})(globalThis, function (color) {
  // Encoded sRGB interpolation with 8-bit rounding. The text is opaque.
  function composite(foreground, background, alpha) {
    if (!Number.isFinite(alpha) || alpha < 0 || alpha > 1) throw new RangeError("Opacity must be between 0 and 1.");
    const channels = hex => color.normalize(hex).match(/../g).map(v => parseInt(v, 16));
    const fg = channels(foreground), bg = channels(background);
    return "#" + fg.map((v, i) => Math.round(v * alpha + bg[i] * (1 - alpha))
      .toString(16).padStart(2, "0")).join("");
  }
  function compositeLinear(foreground, background, alpha) {
    if (!Number.isFinite(alpha) || alpha < 0 || alpha > 1) throw new RangeError("Opacity must be between 0 and 1.");
    const channels = hex => color.normalize(hex).match(/../g).map(v => parseInt(v, 16) / 255);
    const decode = v => v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
    const encode = v => v <= 0.0031308 ? 12.92 * v : 1.055 * v ** (1 / 2.4) - 0.055;
    const fg = channels(foreground), bg = channels(background);
    return "#" + fg.map((v, i) => Math.round(255 * encode(decode(v) * alpha + decode(bg[i]) * (1 - alpha)))
      .toString(16).padStart(2, "0")).join("");
  }
  function blend(space) {
    if (space === "encoded") return composite;
    if (space === "linear") return compositeLinear;
    throw new RangeError("Unknown blending space.");
  }
  function review(text, scrim, backgrounds, alpha, threshold = 4.5, space = "encoded") {
    if (!Array.isArray(backgrounds) || !backgrounds.length ||
        !Number.isFinite(threshold) || threshold < 1 || threshold > 21) throw new RangeError("Provide backgrounds and a contrast threshold.");
    const compositeInSpace = blend(space);
    const samples = backgrounds.map(background => {
      const surface = compositeInSpace(scrim, background, alpha);
      return { background, surface, ratio: color.contrast(text, surface) };
    });
    const worst = Math.min(...samples.map(s => s.ratio));
    return { samples, worst, passes: worst >= threshold };
  }
  // Search all 8-bit opacity steps. Contrast need not be monotonic for arbitrary colors.
  function minimumOpacity(text, scrim, backgrounds, threshold = 4.5, space = "encoded") {
    for (let step = 0; step <= 255; step++) {
      if (review(text, scrim, backgrounds, step / 255, threshold, space).passes) return step;
    }
    return null;
  }
  // Both blend models are channel-monotone. Black and white bound surface luminance.
  function contrastEnvelope(text, scrim, alpha, space = "encoded") {
    const compositeInSpace = blend(space);
    const low = color.luminance(compositeInSpace(scrim, "#000000", alpha));
    const high = color.luminance(compositeInSpace(scrim, "#ffffff", alpha));
    const ink = color.luminance(text);
    const lowerBound = ink < low ? (low + 0.05) / (ink + 0.05)
      : ink > high ? (ink + 0.05) / (high + 0.05) : 1;
    return { low, high, lowerBound };
  }
  return { composite, compositeLinear, review, minimumOpacity, contrastEnvelope };
});
