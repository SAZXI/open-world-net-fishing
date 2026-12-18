const locale = document.getElementById("locale");
const quantity = document.getElementById("quantity");
const preview = document.getElementById("preview");
const measurement = document.getElementById("measurement-input");
const precision = document.getElementById("precision");
function renderMeasurement() {
  const value = document.getElementById("measurement-value");
  const detail = document.getElementById("measurement-detail");
  try {
    if (!measurement.value.trim()) throw new RangeError();
    const result = LocalizationModel.formatMeasurement(locale.value, Number(measurement.value), Number(precision.value));
    value.lang = locale.value;
    value.dir = result.direction;
    value.textContent = result.value;
    detail.textContent = `Displayed precision category: ${result.category}. Default precision category: ${result.defaultCategory}.`;
  } catch {
    value.lang = "en";
    value.dir = "ltr";
    value.textContent = "Enter a weight from 0 to 10,000.";
    detail.textContent = "";
  }
}
function renderPreview() {
  const data = LocalizationModel.formatPreview(locale.value, Number(quantity.value));
  preview.lang = locale.value;
  preview.dir = data.direction;
  document.getElementById("plural-category").textContent = "Plural category: " + data.category;
  for (const [id, value] of Object.entries({
    "preview-title": data.title, "quantity-label": data.prompt,
    selection: data.selection, "sale-value": data.total, review: data.action,
  })) document.getElementById(id).textContent = value;
  const formatter = new Intl.NumberFormat(locale.value, { useGrouping: false });
  for (const option of quantity.options) option.textContent = formatter.format(Number(option.value));
  renderMeasurement();
}
locale.addEventListener("change", renderPreview);
quantity.addEventListener("change", renderPreview);
measurement.addEventListener("change", renderMeasurement);
precision.addEventListener("change", renderMeasurement);
renderPreview();
