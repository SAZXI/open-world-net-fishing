"use strict";

// Rectangular teaching model in CSS pixels. Rounded corners and rendering are excluded.
function focusArea(width, height, thickness, inset = 0) {
  for (const value of [width, height, thickness, inset]) {
    if (!Number.isFinite(value) || value < 0) throw new RangeError("Expected nonnegative finite dimensions");
  }
  if (width === 0 || height === 0) throw new RangeError("Component must have positive dimensions");
  const outerWidth = Math.max(0, width - 2 * inset);
  const outerHeight = Math.max(0, height - 2 * inset);
  const innerWidth = Math.max(0, outerWidth - 2 * thickness);
  const innerHeight = Math.max(0, outerHeight - 2 * thickness);
  return {
    reference: 4 * (width + height),
    indicator: outerWidth * outerHeight - innerWidth * innerHeight,
  };
}

module.exports = { focusArea };
if (require.main === module) {
  for (const thickness of [2, 3]) {
    console.log({ width: 90, height: 30, inset: 3, thickness, ...focusArea(90, 30, thickness, 3) });
  }
}
