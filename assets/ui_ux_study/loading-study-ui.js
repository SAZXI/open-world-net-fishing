(function () {
  const model = globalThis.LoadingStudy;
  const el = id => document.getElementById(id);
  let state = model.initial();
  let announcedStatus = "ready";
  function render() {
    el("selection").textContent = "Selected · " + state.selected;
    const cached = state.cache[state.selected];
    el("skeleton").hidden = !(state.status === "loading" && el("presentation").value === "skeleton");
    el("record").textContent = cached
      ? cached.value + " · Updated at " + cached.updated + " ms"
      : "No previous record available";
    const messages = {
      ready: "Records ready.",
      waiting: "Request sent.",
      refreshing: "Refresh requested.",
      loading: "Loading records…",
      "refreshing-indicator": "Refreshing previous records…",
      "stale-error": "Refresh failed. Previous records may be out of date.",
      error: "Records could not be loaded. Start another request to retry."
    };
    if (el("feedback").textContent !== messages[state.status]) el("feedback").textContent = messages[state.status];
    // Announce meaningful state changes, without speaking the short pending phase.
    if (state.status !== announcedStatus) {
      if (["loading", "refreshing-indicator", "stale-error", "error", "ready"].includes(state.status))
        el("announcement").textContent = messages[state.status];
      else if (el("announcement").textContent) el("announcement").textContent = "";
      announcedStatus = state.status;
    }
    el("time").textContent = state.now + " ms";
    el("log").replaceChildren();
    for (const line of state.log) {
      const item = document.createElement("li");
      item.textContent = line;
      el("log").appendChild(item);
    }
  }
  el("start").addEventListener("click", () => {
    state = model.start(state, { collection: el("collection").value, delay: Number(el("delay").value), fail: el("fail").checked });
    render();
  });
  el("presentation").addEventListener("change", render);
  for (const button of document.querySelectorAll("[data-step]")) {
    button.addEventListener("click", () => { state = model.advance(state, Number(button.dataset.step)); render(); });
  }
  el("reset").addEventListener("click", () => {
    state = model.initial();
    announcedStatus = "ready";
    el("announcement").textContent = "";
    render();
  });
  render();
})();
