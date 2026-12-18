(function (root, factory) {
  if (typeof module === "object" && module.exports) module.exports = factory;
  else factory(root.HarborComparison, document);
})(globalThis, function (model, doc) {
  const sort = doc.getElementById("sort");
  const direction = doc.getElementById("direction");
  const body = doc.getElementById("catch-rows");
  function render() {
    const rows = model.order(model.stations, sort.value, direction.value);
    body.replaceChildren();
    rows.forEach(row => {
      const tr = doc.createElement("tr");
      const heading = doc.createElement("th");
      const id = "row-" + model.stations.indexOf(row);
      heading.id = id;
      heading.scope = "row";
      heading.textContent = row.name;
      tr.appendChild(heading);
      [...row.morning, ...row.evening].forEach((value, i) => {
        const cell = doc.createElement("td");
        cell.setAttribute("headers", id + " " + ["morning mp", "morning ms", "evening ep", "evening es"][i]);
        cell.textContent = model.display(value);
        tr.appendChild(cell);
      });
      body.appendChild(tr);
    });
    const label = { name: "station name", morning: "morning total", evening: "evening total" }[sort.value];
    doc.getElementById("sort-status").textContent = "Sorted by " + label + ", " + direction.value + ". Missing totals appear last.";
  }
  sort.addEventListener("change", render);
  direction.addEventListener("change", render);
  render();
});
