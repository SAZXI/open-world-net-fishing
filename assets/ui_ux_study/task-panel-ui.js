(function () {
  const model = DailyPractice;
  const el = id => document.getElementById(id);
  let authority = model.create(), state = authority, period = "Daily", pending = null, uncertain = null;
  const cards = [];
  const titles = ["Catch fish in Challenge Mode", "Visit fishing spots", "Sell fish at the market"];
  for (let i = 0; i < 4; i++) {
    const card = document.createElement("article");
    card.className = "panel-card";
    const title = document.createElement("h3"), description = document.createElement("p");
    const progress = document.createElement("progress"), button = document.createElement("button");
    button.type = "button";
    progress.max = 1;
    if (i === 3) progress.hidden = true;
    button.addEventListener("click", () => send(i === 3 ? "Bonus" : String(i)));
    card.append(title, description, progress, button);
    el("panel-list").append(card);
    cards.push({ title, description, progress, button });
  }
  function available(button, enabled) {
    button.setAttribute("aria-disabled", String(!enabled));
  }
  function updateScrollHint() {
    const list = el("panel-list"), hint = el("panel-scroll-hint");
    const above = list.scrollTop > 1;
    const below = list.scrollTop + list.clientHeight < list.scrollHeight - 1;
    const overflow = !el("task-panel").hidden && list.clientHeight > 0 && (above || below);
    hint.hidden = !overflow;
    hint.textContent = !overflow ? "" : above && below ? "More tasks above and below"
      : below ? "More tasks below" : "More tasks above";
  }
  function render() {
    const current = state[period], summary = model.summary(current);
    for (const name of ["Daily", "Weekly"]) {
      el("panel-" + name.toLowerCase()).setAttribute("aria-pressed", String(period === name));
    }
    el("panel-title").textContent = period + " tasks";
    el("panel-summary").textContent = `${summary.completed}/3 completed · ${summary.ready} rewards ready`;
    el("open-panel").textContent = `Open tasks · ${model.summary(state.Daily).ready} daily, ${model.summary(state.Weekly).ready} weekly rewards ready`;
    current.tasks.forEach((task, i) => {
      const card = cards[i], ready = task.progress >= task.target && !task.claimed;
      card.title.textContent = titles[i];
      card.description.textContent = `${task.progress}/${task.target} completed`;
      card.progress.value = Math.min(1, task.progress / task.target);
      card.progress.setAttribute("aria-label", titles[i] + " progress");
      card.button.textContent = task.claimed ? "Claimed" : ready ? "Claim" : "In progress";
      if (pending?.period === period && pending.target === task.id) card.button.textContent = "Claiming…";
      card.button.setAttribute("aria-label", titles[i] + ": " + card.button.textContent);
      available(card.button, ready && !pending && !uncertain);
    });
    const bonus = cards[3];
    bonus.title.textContent = "All tasks bonus";
    bonus.description.textContent = `Complete all 3 tasks · ${summary.completed}/3`;
    bonus.button.textContent = current.bonusClaimed ? "Claimed" : summary.bonusReady ? "Claim bonus" : "Locked";
    if (pending?.period === period && pending.target === "Bonus") bonus.button.textContent = "Claiming…";
    bonus.button.setAttribute("aria-label", "All tasks bonus: " + bonus.button.textContent);
    available(bonus.button, summary.bonusReady && !pending && !uncertain);
    el("panel-all").textContent = pending?.period === period && pending.target === "All"
      ? "Claiming…" : "Claim all " + period.toLowerCase() + " rewards";
    available(el("panel-all"), summary.ready > 0 && !pending && !uncertain);
    el("panel-check").hidden = !uncertain;
    updateScrollHint();
  }
  function send(target) {
    if (pending || uncertain) return;
    const current = state[period];
    const ready = target === "All" ? model.summary(current).ready > 0 :
      target === "Bonus" ? model.summary(current).bonusReady :
      current.tasks.some(t => t.id === target && t.progress >= t.target && !t.claimed);
    if (!ready) return;
    const request = { period, target, generation: current.generation };
    const fail = el("panel-fail").checked;
    const lost = el("panel-lost").checked;
    el("panel-fail").checked = false;
    el("panel-lost").checked = false;
    pending = request;
    el("panel-status").textContent = `Claiming ${period.toLowerCase()} rewards…`;
    render();
    setTimeout(() => {
      pending = null;
      if (fail) el("panel-status").textContent = "Claim failed. Rewards are unchanged. Try again.";
      else {
        const result = model.claim(authority, request);
        authority = result.state;
        if (lost) {
          uncertain = { request, result };
          el("panel-status").textContent = "The claim outcome is unknown. Check its status before claiming again.";
        } else {
          state = authority;
          el("panel-status").textContent = result.count
            ? `Claimed ${result.count} ${request.period.toLowerCase()} rewards.` : result.reason;
        }
      }
      render();
    }, 700);
  }
  el("open-panel").addEventListener("click", () => {
    el("task-panel").hidden = false;
    el("open-panel").setAttribute("aria-expanded", "true");
    el("panel-title").focus();
    updateScrollHint();
  });
  el("close-panel").addEventListener("click", () => {
    el("task-panel").hidden = true;
    el("open-panel").setAttribute("aria-expanded", "false");
    el("open-panel").focus();
  });
  for (const name of ["Daily", "Weekly"]) {
    el("panel-" + name.toLowerCase()).addEventListener("click", () => { period = name; render(); });
  }
  el("panel-all").addEventListener("click", () => send("All"));
  el("panel-check").addEventListener("click", () => {
    if (!uncertain) return;
    const { request, result } = uncertain;
    state = authority;
    uncertain = null;
    el("panel-status").textContent = result.count
      ? `Claim confirmed · ${result.count} ${request.period.toLowerCase()} rewards claimed.`
      : `Claim not completed · ${result.reason}.`;
    el("panel-status").focus();
    render();
  });
  el("panel-complete").addEventListener("click", () => {
    authority = model.complete(authority, period);
    if (!uncertain) state = authority;
    el("panel-status").textContent = period + " tasks completed in the simulation.";
    render();
  });
  el("panel-reset").addEventListener("click", () => {
    authority = model.reset(authority, period);
    if (!uncertain) state = authority;
    el("panel-status").textContent = period + " period reset.";
    render();
  });
  el("panel-list").addEventListener("scroll", updateScrollHint);
  if (typeof ResizeObserver !== "undefined") {
    const observer = new ResizeObserver(updateScrollHint);
    observer.observe(el("panel-list"));
  }
  render();
})();
