const { contrastEnvelope, review } = require("../scrim-model.js");
// Source colors from NetHudController. Alpha is 1 minus BackgroundTransparency.
const states = [
  { name: "Auto on", text: "#ffffff", panel: "#26a872", alpha: 0.92 },
  { name: "Challenge on", text: "#19140a", panel: "#d69a30", alpha: 0.95 },
  { name: "Challenge off", text: "#f5f8ff", panel: "#181f2c", alpha: 0.82 },
  { name: "Feedback default", text: "#f5f8ff", panel: "#18202c", alpha: 0.88 },
  { name: "Net capacity", text: "#faecaf", panel: "#121822", alpha: 0.8 },
  { name: "Feedback gold", text: "#f5f8ff", panel: "#a87a18", alpha: 0.88 },
  { name: "Feedback success", text: "#f5f8ff", panel: "#227c5e", alpha: 0.88 },
  { name: "Feedback missed timing", text: "#f5f8ff", panel: "#404c5e", alpha: 0.88 },
  { name: "Feedback error", text: "#f5f8ff", panel: "#842e34", alpha: 0.88 },
  { name: "Feedback catch", text: "#f5f8ff", panel: "#205c44", alpha: 0.88 },
];
function evaluate(state, space = "encoded") {
  const { text, panel, alpha } = state;
  return { ...contrastEnvelope(text, panel, alpha, space),
    samples: review(text, panel, ["#000000", "#ffffff", "#16465c", "#e6ce9b"], alpha, 4.5, space).samples };
}
module.exports = { states, evaluate };
if (require.main === module) {
  for (const state of states) console.log(state.name, "encoded / linear bounds",
    evaluate(state).lowerBound.toFixed(2), "/", evaluate(state, "linear").lowerBound.toFixed(2));
  for (const state of [
    { name: "Auto with darker green", text: "#ffffff", panel: "#126044", alpha: 0.92 },
    { name: "Auto with dark text", text: "#102432", panel: "#26a872", alpha: 0.92 },
  ]) console.log(state.name, "conservative model bound", evaluate(state).lowerBound.toFixed(2));
}
