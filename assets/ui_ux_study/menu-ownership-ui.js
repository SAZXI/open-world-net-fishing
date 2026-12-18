(() => {
  const el = id => document.getElementById(id);
  let models;
  function render() {
    for (const [policy, model] of Object.entries(models)) {
      el(policy + "-state").textContent = "Visible · " + (model.visible().join(", ") || "Gameplay") +
        " / Auto requested · " + (model.auto ? "on" : "off");
      el(policy + "-log").replaceChildren(...model.events.slice(-8).reverse().map(event => {
        const item = document.createElement("li");
        item.textContent = event;
        return item;
      }));
    }
  }
  function reset() {
    models = { source: new MenuOwnership.MenuOwnership("source"), exclusive: new MenuOwnership.MenuOwnership("exclusive") };
    render();
  }
  for (const button of document.querySelectorAll("[data-key]")) {
    button.addEventListener("click", () => {
      for (const model of Object.values(models)) model.key(button.dataset.key, el("processed").checked);
      render();
    });
  }
  el("reset").addEventListener("click", reset);
  reset();
})();
