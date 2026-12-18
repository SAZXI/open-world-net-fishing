const form = document.getElementById("filters");
const results = document.getElementById("collection-list");
const count = document.getElementById("result-count");
const empty = document.getElementById("no-results");
let lastFilter = "";
function renderCollection() {
  const options = {
    query: document.getElementById("query").value,
    zone: document.getElementById("zone").value,
    rarity: document.getElementById("rarity").value,
    status: document.getElementById("discovery").value,
  };
  const key = JSON.stringify(options);
  if (key === lastFilter) return;
  lastFilter = key;
  const matches = CollectionModel.filter(CollectionModel.entries, options);
  results.replaceChildren();
  for (const item of matches) {
    const row = document.createElement("li");
    const name = document.createElement("strong");
    name.textContent = item.name;
    const detail = document.createElement("span");
    detail.textContent = `${item.zone} · ${item.rarity} · ${item.discovered ? "Discovered" : "Undiscovered"}`;
    row.append(name, detail);
    results.append(row);
  }
  const message = `${matches.length} of ${CollectionModel.entries.length} species`;
  if (count.textContent !== message) count.textContent = message;
  empty.hidden = matches.length > 0;
}
form.addEventListener("input", renderCollection);
form.addEventListener("change", renderCollection);
form.addEventListener("submit", event => event.preventDefault());
form.addEventListener("reset", () => setTimeout(renderCollection, 0));
document.getElementById("recover-filters").addEventListener("click", () => {
  form.reset();
  document.getElementById("query").focus();
});
renderCollection();
