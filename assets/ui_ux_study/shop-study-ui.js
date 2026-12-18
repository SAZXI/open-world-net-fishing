(function () {
  const model = globalThis.ShopStudy;
  const el = id => document.getElementById(id);
  let state = model.initial();
  function render() {
    const item = model.items[state.item], view = state.view;
    const owned = view.owned.includes(state.item);
    el("item").value = state.item;
    el("item").disabled = state.phase !== "idle";
    el("balance").textContent = (state.phase === "unknown" ? "Last confirmed balance · " : "Balance · ") +
      view.coins.toLocaleString("en-US") + " coins";
    el("name").textContent = item.name;
    el("price").textContent = item.price.toLocaleString("en-US") + " " + item.currency;
    el("shortfall").textContent = !owned && item.currency === "Coins" && view.coins < item.price
      ? "Need " + (item.price - view.coins).toLocaleString("en-US") + " more coins." : "";
    el("ownership").textContent = state.phase === "unknown" ? "Ownership unconfirmed" :
      owned ? (view.equipped === state.item ? "Equipped" : "Owned") : "Not owned";
    el("buy").textContent = item.currency === "Robux" ? "Open platform prompt" : "Buy and equip";
    el("buy").hidden = owned || state.phase === "unknown";
    el("buy").disabled = state.phase !== "idle" || (item.currency === "Coins" && view.coins < item.price);
    el("equip").hidden = !owned || view.equipped === state.item;
    el("check").hidden = state.phase !== "unknown";
    el("earn").disabled = state.phase !== "idle";
    for (const id of ["success", "reject", "lost"]) el(id).disabled = state.phase !== "pending";
    for (const id of ["cancel", "complete"]) el(id).disabled = state.phase !== "prompt";
    if (el("status").textContent !== state.message) el("status").textContent = state.message;
  }
  function send(action) {
    const focused = document.activeElement;
    state = model.update(state, action);
    render();
    if (focused && (focused.hidden || focused.disabled)) {
      const fallback = !el("check").hidden ? el("check") :
        !el("equip").hidden ? el("equip") : el("status");
      fallback.focus();
    }
  }
  el("item").addEventListener("change", () => send({ type: "select", item: el("item").value }));
  for (const [id, type] of [["buy", "buy"], ["equip", "equip"], ["check", "check"], ["earn", "earn"],
    ["cancel", "prompt-cancel"], ["complete", "prompt-complete"]])
    el(id).addEventListener("click", () => send({ type }));
  for (const [id, outcome] of [["success", "success"], ["reject", "reject"], ["lost", "lost"]])
    el(id).addEventListener("click", () => send({ type: "deliver", outcome }));
  el("reset").addEventListener("click", () => { state = model.initial(); render(); });
  render();
})();
