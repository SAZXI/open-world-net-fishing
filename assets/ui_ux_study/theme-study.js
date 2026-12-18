(function (root, factory) {
  if (typeof module === "object" && module.exports) module.exports = factory(require("./color-model.js"));
  else {
    const api = factory(root.ColorModel);
    api.init(document);
  }
})(globalThis, function (colors) {
  const pairs = [
    ["Body text on page", "--text", "--background", 4.5],
    ["Body text on surface", "--text", "--surface", 4.5],
    ["Primary label on fill", "--background", "--accent", 4.5],
    ["Link on surface", "--accent", "--surface", 4.5],
    ["Focus on surface", "--focus", "--surface", 3],
    ["Control border on surface", "--border", "--surface", 3],
  ];
  function audit(tokens) {
    return pairs.map(([label, foreground, background, minimum]) => {
      const ratio = colors.contrast(tokens[foreground], tokens[background]);
      return { label, foreground, background, minimum, ratio, passes: ratio >= minimum };
    });
  }
  function init(doc) {
    const el = id => doc.getElementById(id);
    const root = doc.documentElement;
    const roles = [...new Set(pairs.flatMap(p => [p[1], p[2]]))];
    function update() {
      root.dataset.theme = el("theme-choice").value;
      root.dataset.change = el("accent-change").checked ? "preview" : "";
      const style = doc.defaultView.getComputedStyle(root);
      const tokens = Object.fromEntries(roles.map(role => [role, style.getPropertyValue(role).trim()]));
      const results = audit(tokens);
      el("pair-results").replaceChildren();
      for (const result of results) {
        const row = doc.createElement("tr");
        const label = doc.createElement("th");
        label.scope = "row";
        label.textContent = result.label;
        row.appendChild(label);
        for (const value of [result.ratio.toFixed(2) + ":1", (result.passes ? "Pass" : "Review") + " · " + result.minimum + ":1"]) {
          const cell = doc.createElement("td");
          cell.textContent = value;
          row.appendChild(cell);
        }
        el("pair-results").appendChild(row);
      }
      el("theme-status").textContent = results.filter(result => !result.passes).length + " color pairs need review.";
    }
    ["theme-choice", "accent-change"].forEach(id => el(id).addEventListener("change", update));
    ["preview-action", "preview-secondary"].forEach(id => el(id).addEventListener("click", () => {
      el("preview-status").textContent = id === "preview-action" ? "Primary action activated." : "Secondary action activated.";
    }));
    update();
  }
  return { audit, init };
});
