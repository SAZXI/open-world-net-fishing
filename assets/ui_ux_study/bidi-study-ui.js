(function () {
  const byId = id => document.getElementById(id);
  let index = 0;
  function render() {
    const locale = byId("locale").value;
    const v = BidiStudy.view(locale, index, byId("name").value);
    byId("receipt").lang = locale;
    byId("receipt").dir = v.dir;
    const fields = { title: v.title, "fish-label": v.fish + ":", "fish-name": v.name, sku: v.sku,
      "price-label": v.price + ":", amount: v.amount, coins: v.coins,
      "previous-label": v.previous, "next-label": v.next };
    for (const [id, value] of Object.entries(fields)) byId(id).textContent = value;
    byId("previous").setAttribute("aria-disabled", String(!v.hasPrevious));
    byId("next").setAttribute("aria-disabled", String(!v.hasNext));
  }
  byId("locale").addEventListener("change", render);
  byId("name").addEventListener("input", render);
  byId("previous").addEventListener("click", () => { index = BidiStudy.step(index, -1); render(); });
  byId("next").addEventListener("click", () => { index = BidiStudy.step(index, 1); render(); });
  render();
})();
