(function (root, factory) {
  const api = factory(typeof module === "object" && module.exports ? require("./color-model.js") : root.ColorModel);
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.CvdModel = api;
})(globalThis, function (color) {
  // Machado, Oliveira and Fernandes (2009), Table 1, severity 1.0.
  // Matrices operate on linear RGB. Output is clipped to the sRGB gamut.
  const matrices = {
    protan: [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
    deutan: [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]],
    tritan: [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]],
  };
  function simulate(hex, type = "original") {
    const normalized = color.normalize(hex);
    if (type === "original") return "#" + normalized;
    if (!Object.hasOwn(matrices, type)) throw new RangeError("Unknown simulation type.");
    const decode = v => v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
    const encode = v => v <= 0.0031308 ? 12.92 * v : 1.055 * v ** (1 / 2.4) - 0.055;
    const rgb = normalized.match(/../g).map(v => decode(parseInt(v, 16) / 255));
    return "#" + matrices[type].map(row => {
      const value = Math.max(0, Math.min(1, row.reduce((sum, v, i) => sum + v * rgb[i], 0)));
      return Math.round(255 * encode(value)).toString(16).padStart(2, "0");
    }).join("");
  }
  return { simulate };
});
