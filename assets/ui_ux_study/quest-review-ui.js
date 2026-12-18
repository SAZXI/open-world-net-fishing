(function () {
  const el = id => document.getElementById(id);
  let state = QuestReview.create();
  let review = QuestReview.preview(state);
  let mode = "review";
  let operation = 0;
  function render() {
    const ready = (mode === "review" || mode === "pending") && review.status === "ready";
    el("quest-heading").textContent = mode === "complete" ? "Quest completed" : mode === "details" ? "Quest details" : "Review turn-in";
    el("fish-list").replaceChildren();
    if (ready) {
      el("review-summary").textContent = "3 Perch selected";
      for (const fish of review.fish) {
        const row = document.createElement("li");
        const name = document.createElement("strong");
        name.textContent = `${fish.species} · ${fish.mutated ? "Mutated" : "Ordinary"}`;
        const detail = document.createElement("span");
        detail.textContent = `${fish.weight} kg · ${fish.value} coins`;
        row.append(name, detail);
        el("fish-list").append(row);
      }
      const selectedMutated = review.fish.some(f => f.mutated);
      el("retained").className = selectedMutated ? "quest-warning" : "";
      el("retained").textContent = selectedMutated ? "A mutated fish is included in this turn-in." :
        review.retainedMutated ? "Your mutated Perch stays in your bag." : "No mutated Perch is selected.";
    } else {
      el("review-summary").textContent = mode === "complete" ? "Fish delivered and rewards granted." :
        mode === "details" ? "Deliver 3 Perch to Barnaby." :
        review.status === "missing" ? `${review.count} of ${review.required} Perch in your bag.` : "Review the current bag before continuing.";
      el("retained").textContent = "";
    }
    el("fish-list").hidden = !ready;
    el("retained").hidden = !ready;
    el("consequence").hidden = !ready;
    el("confirm").hidden = !ready;
    el("confirm").setAttribute("aria-disabled", String(mode === "pending"));
    el("confirm").textContent = mode === "pending" ? "Submitting…" : "Turn in 3 fish";
    el("back").setAttribute("aria-disabled", String(mode === "pending"));
    el("back").hidden = mode === "complete" || mode === "details";
    el("review-again").hidden = ready || mode === "complete" || mode === "pending";
    el("reward").hidden = mode === "complete";
  }
  function headingFocus() { el("quest-heading").focus(); }
  el("back").addEventListener("click", () => {
    if (mode === "pending") return;
    operation++;
    mode = "details";
    el("status").textContent = "Turn-in canceled. Your fish are unchanged.";
    render(); headingFocus();
  });
  el("review-again").addEventListener("click", () => {
    review = QuestReview.preview(state);
    mode = review.status === "complete" ? "complete" : "review";
    el("status").textContent = review.status === "missing" ? "Collect more Perch before turning in." : "Review updated.";
    render(); headingFocus();
  });
  el("confirm").addEventListener("click", () => {
    if (mode !== "review" || review.status !== "ready") return;
    mode = "pending";
    const ticket = ++operation, revision = review.revision;
    el("status").textContent = "Submitting turn-in…";
    // Keep the reviewed fish visible while the simulated request is pending.
    render();
    setTimeout(() => {
      if (ticket !== operation) return;
      const result = QuestReview.confirm(state, revision);
      state = result.state;
      if (result.status === "success") {
        mode = "complete";
        el("status").textContent = `Completed. +${result.coins} coins · +${result.xp} XP.`;
      } else {
        mode = "review";
        review = { status: "stale" };
        el("status").textContent = "Your bag changed. Review the current selection before turning in.";
      }
      const focusWasOnAction = document.activeElement === el("confirm") || document.activeElement === document.body;
      render();
      if (focusWasOnAction) headingFocus();
    }, 700);
  });
  el("change-bag").addEventListener("click", () => {
    const next = QuestReview.removeFish(state);
    if (next === state) { el("status").textContent = "No ordinary Perch remains to remove."; return; }
    state = next;
    el("status").textContent = "An ordinary Perch was removed in the simulation.";
  });
  el("reset").addEventListener("click", () => {
    operation++;
    state = QuestReview.create(); review = QuestReview.preview(state); mode = "review";
    el("status").textContent = "Practice reset.";
    render();
  });
  render();
})();
