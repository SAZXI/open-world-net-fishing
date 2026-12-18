(() => {
  const el = id => document.getElementById(id);
  const node = (tag, text) => { const n = document.createElement(tag); n.textContent = text; return n; };
  function draw() {
    const data = TransitModel.evaluate({ earliest: Number(el("earliest").value), stepFree: el("step-free").checked,
      sort: el("sort").value, feed: el("feed").value });
    const results = el("results"), excluded = el("excluded");
    results.replaceChildren();
    excluded.replaceChildren();
    for (const route of data.results) {
      const article = document.createElement("article");
      article.append(node("h3", route.name), node("p", `${TransitModel.time(route.depart)} – ${TransitModel.time(route.arrive)} · ${route.timing}`));
      const access = { yes: "Listed as step-free", no: "Not step-free", unknown: "Step-free access unconfirmed" }[route.access];
      article.append(node("p", `${route.transfers} transfers · ${access}`));
      const legs = document.createElement("ol");
      route.legs.forEach((leg, index) => {
        if (index > 0) {
          const available = leg.depart - route.legs[index - 1].arrive;
          legs.append(node("li", `Transfer · ${available} min available, ${route.transferMinutes} min required`));
        }
        legs.append(node("li", `${leg.name} · ${TransitModel.time(leg.depart)} – ${TransitModel.time(leg.arrive)}`));
      });
      article.append(legs);
      results.append(article);
    }
    for (const route of data.excluded) excluded.append(node("li", `${route.name} · ${route.reason}${route.reasonDetail ? ` (${route.reasonDetail})` : ""}`));
    if (!data.excluded.length) excluded.append(node("li", "No routes excluded."));
    if (!data.results.length) el("exclusion-details").open = true;
    el("journey-status").textContent = `${data.results.length} options. ` + ({ live: "Live estimates may change.",
      stale: "Live data is stale. Showing schedules; current disruptions are unknown.",
      offline: "Live data unavailable. Showing schedules; current disruptions are unknown." })[data.feed] +
      (data.results.length ? "" : " Excluded routes are expanded below. Try an earlier departure if possible.");
  }
  el("search-form").addEventListener("submit", event => { event.preventDefault(); draw(); });
  draw();
})();
