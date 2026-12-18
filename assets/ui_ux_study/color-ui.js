const foreground = document.getElementById("foreground");
const background = document.getElementById("background");
function updateColors() {
  const a = foreground.value, b = background.value;
  const result = ColorModel.assess(a, b);
  const preview = document.getElementById("color-preview");
  preview.style.color = a;
  preview.style.backgroundColor = b;
  document.getElementById("color-values").textContent = `Foreground ${a} · Background ${b}`;
  document.getElementById("ratio").textContent = `Contrast ratio ${result.ratio.toFixed(2)}:1`;
  const list = document.getElementById("results");
  list.replaceChildren();
  for (const [label, passes] of [
    ["Normal text AA", result.normalAA], ["Large text AA", result.largeAA],
    ["Meaningful non-text graphics", result.nonText], ["Normal text AAA", result.normalAAA],
    ["Large text AAA", result.largeAAA],
  ]) {
    const item = document.createElement("li");
    item.textContent = `${label} · ${passes ? "Meets threshold" : "Below threshold"}`;
    list.append(item);
  }
}
foreground.addEventListener("input", updateColors);
background.addEventListener("input", updateColors);
updateColors();
