(function () {
  const model = globalThis.LicenseStudy;
  const el = id => document.getElementById(id);
  let state = model.initial();
  const dialog = el("confirm");
  function render() {
    el("scene").classList.toggle("compact", el("layout").value === "compact");
    el("scene").classList.toggle("phone", el("width").value === "phone");
    el("level").textContent = "Lv. " + state.level;
    el("rank").textContent = state.rank;
    el("xp").textContent = state.xp + "/" + state.nextXp + " XP";
    el("fill").style.width = (100 * state.xp / state.nextXp) + "%";
    el("pill").setAttribute("aria-label", "License, level " + state.level + ", " + state.rank + ", " + state.xp + " of " + state.nextXp + " XP");
    el("pill").setAttribute("aria-expanded", String(state.open));
    el("panel").hidden = !state.open;
    el("full-rank").textContent = "Rank · " + state.rank;
    el("next-rank").textContent = "Next rank · " + state.nextRank + " (Lv. " + state.nextRankLevel + ")";
    el("requirements").textContent = "Level " + state.level + "/10 · Catches " + state.catches + "/120";
    el("coins").textContent = "Current coins · " + state.coins;
    el("confirm-description").textContent = "Your " + state.coins + " coins and license level " + state.level + " will reset in this simulation.";
    el("rebirth").disabled = !model.eligible(state);
    if (!dialog.open && el("status").textContent !== state.message) el("status").textContent = state.message;
  }
  function send(action) {
    state = model.update(state, action);
    render();
  }
  function reset() {
    state = model.initial(el("long").checked);
    if (el("locked").checked) state = { ...model.lowerRank(state, 4), catches: 35 };
    render();
  }
  el("pill").addEventListener("click", () => send(state.open ? "close" : "open"));
  el("close").addEventListener("click", () => { send("close"); el("pill").focus(); });
  el("rebirth").addEventListener("click", () => {
    send("request");
    if (state.confirming) dialog.showModal();
  });
  el("cancel").addEventListener("click", () => dialog.close());
  el("accept").addEventListener("click", () => {
    send("confirm");
    dialog.close();
  });
  dialog.addEventListener("close", () => {
    send("cancel");
    if (!el("rebirth").disabled) el("rebirth").focus();
    else el("close").focus();
  });
  ["long", "locked"].forEach(id => el(id).addEventListener("change", reset));
  ["layout", "width"].forEach(id => el(id).addEventListener("change", render));
  el("reset").addEventListener("click", reset);
  render();
})();
