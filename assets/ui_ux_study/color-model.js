(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.ColorModel = api;
})(globalThis, function () {
  function normalize(hex) {
    if (typeof hex !== "string" || !/^#(?:[\da-f]{3}|[\da-f]{6})$/i.test(hex)) throw new RangeError("Use an opaque hex color.");
    const value = hex.slice(1);
    return (value.length === 3 ? [...value].map(c => c + c).join("") : value).toLowerCase();
  }
  function luminance(hex) {
    const channels = normalize(hex).match(/../g).map(c => parseInt(c, 16) / 255);
    const [r, g, b] = channels.map(c => c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }
  function contrast(a, b) {
    const x = luminance(a), y = luminance(b);
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
  }
  function assess(a, b) {
    const ratio = contrast(a, b);
    return { ratio, normalAA: ratio >= 4.5, largeAA: ratio >= 3, nonText: ratio >= 3,
      normalAAA: ratio >= 7, largeAAA: ratio >= 4.5 };
  }
  return { normalize, luminance, contrast, assess };
});
