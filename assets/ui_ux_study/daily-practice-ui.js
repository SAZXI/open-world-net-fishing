(function () {
  const model = DailyPractice;
  const el = id => document.getElementById(id);
  let state = model.create();
  let active = "Daily";
  let pending = false;
  const cards = [];
  for (let i = 0; i < 4; i++) {
    const card = document.createElement("div");
    card.className = "task-card";
    const label = document.createElement("p");
    const button = document.createElement("button");
    button.className = "secondary";
    button.addEventListener("click", () => send(i === 3 ? "Bonus" : String(i)));
    card.append(label, button);
    el("tasks").append(card);
    cards.push({ label, button });
  }
  function available(button, enabled) {
    button.setAttribute("aria-disabled", String(!enabled));
  }
  function render() {
    const daily = model.summary(state.Daily), weekly = model.summary(state.Weekly);
    el("pill").textContent = `Daily ${daily.completed}/3 · ${daily.ready} daily rewards ready · ${weekly.ready} weekly rewards ready`;
    for (const name of ["Daily", "Weekly"]) el(name.toLowerCase()).setAttribute("aria-pressed", String(active === name));
    el("heading").textContent = `${active} tasks`;
    el("claim-all").textContent = `Claim all ${active.toLowerCase()} rewards`;
    const current = state[active], summary = model.summary(current);
    el("summary").textContent = `${summary.completed}/3 completed · ${summary.ready} rewards ready in this period`;
    current.tasks.forEach((task, i) => {
      const ready = task.progress >= task.target && !task.claimed;
      cards[i].label.textContent = `${task.title} · ${task.progress}/${task.target}`;
      cards[i].button.textContent = task.claimed ? "Claimed" : ready ? "Claim" : "In progress";
      cards[i].button.setAttribute("aria-label", `${task.title}: ${cards[i].button.textContent}`);
      available(cards[i].button, ready && !pending);
    });
    cards[3].label.textContent = "Complete all tasks · Bonus";
    cards[3].button.textContent = current.bonusClaimed ? "Claimed" : summary.bonusReady ? "Claim bonus" : "Locked";
    cards[3].button.setAttribute("aria-label", `Bonus: ${cards[3].button.textContent}`);
    available(cards[3].button, summary.bonusReady && !pending);
    available(el("claim-all"), summary.ready > 0 && !pending);
  }
  function send(target) {
    if (pending) return;
    const current = state[active];
    const ready = target === "All" ? model.summary(current).ready > 0 : target === "Bonus" ? model.summary(current).bonusReady :
      current.tasks.some(t => t.id === target && t.progress >= t.target && !t.claimed);
    if (!ready) return;
    const request = { period: active, generation: current.generation, target };
    const fail = el("fail").checked;
    el("fail").checked = false;
    pending = true;
    el("status").textContent = `Claiming ${request.period.toLowerCase()} rewards…`;
    render();
    setTimeout(() => {
      pending = false;
      if (fail) el("status").textContent = "Claim failed. Your rewards are unchanged. Try again.";
      else {
        const result = model.claim(state, request);
        state = result.state;
        el("status").textContent = result.count ? `Claimed ${result.count} ${request.period.toLowerCase()} rewards.` : result.reason;
      }
      render();
    }, 700);
  }
  for (const name of ["Daily", "Weekly"]) el(name.toLowerCase()).addEventListener("click", () => { active = name; render(); });
  el("claim-all").addEventListener("click", () => send("All"));
  el("complete").addEventListener("click", () => {
    state = model.complete(state, active);
    el("status").textContent = `${active} tasks completed in the simulation.`;
    render();
  });
  el("reset").addEventListener("click", () => {
    state = model.reset(state, active);
    el("status").textContent = `${active} period reset.`;
    render();
  });
  render();
})();
