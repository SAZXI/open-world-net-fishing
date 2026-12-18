const capture = require("./blend-capture-samples.json");
const { composite, compositeLinear } = require("../scrim-model.js");
function compare(cases = capture.cases) {
  if (!cases.length) throw new RangeError("Provide captured swatches.");
  const rows = cases.map(c => {
    const error = fn => {
      const hex = fn(c.panel, c.background, c.alpha);
      const rgb = hex.slice(1).match(/../g).map(v => parseInt(v, 16));
      return { rgb, mae: rgb.reduce((sum, v, i) => sum + Math.abs(v - c.observed[i]), 0) / 3 };
    };
    return { observed: c.observed, encoded: error(composite), linear: error(compositeLinear) };
  });
  const mean = space => rows.reduce((sum, row) => sum + row[space].mae, 0) / rows.length;
  return { rows, encodedMae: mean("encoded"), linearMae: mean("linear") };
}
module.exports = { compare };
if (require.main === module) console.log(JSON.stringify(compare(), null, 2));
