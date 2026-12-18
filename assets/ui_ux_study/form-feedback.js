(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.FormFeedback = api;
})(globalThis, function () {
  const segmenter = typeof Intl.Segmenter === "function" ? new Intl.Segmenter(undefined, { granularity: "grapheme" }) : null;
  function characterCount(value) {
    const text = value.trim();
    return segmenter ? [...segmenter.segment(text)].length : [...text].length;
  }
  function validate({ name, distance }) {
    const errors = {};
    const length = characterCount(name);
    if (length < 2 || length > 24) errors.name = "Enter a waypoint name with 2 to 24 characters.";
    const n = Number(distance);
    if (!/^\d+$/.test(distance.trim()) || !Number.isSafeInteger(n) || n < 1 || n > 100) {
      errors.distance = "Enter a whole distance from 1 to 100 meters.";
    }
    return errors;
  }
  return { validate, characterCount };
});
