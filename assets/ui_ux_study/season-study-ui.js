(() => {
  const el = id => document.getElementById(id);
  let state = SeasonStudy.create();
  function draw() {
    const view = SeasonStudy.view(state);
    el("rank-status").textContent = view.message;
    el("rank-details").hidden = !view.rank;
    el("retry").hidden = state.phase !== "error";
    el("load-ok").disabled = el("load-fail").disabled = state.phase !== "loading";
    for (const id of ["board-empty", "board-full", "board-fail"]) el(id).disabled = state.phase !== "ready";
    if (view.rank) {
      el("division").textContent = view.rank.rank;
      el("rp").textContent = `${view.rank.rp.toLocaleString()} / ${view.rank.next.toLocaleString()} RP`;
      el("progress").value = view.rank.progress;
      el("rule").textContent = view.rank.rule;
      el("board-status").textContent = view.boardMessage;
      if (view.rank.recap) {
        const recap = view.rank.recap;
        el("recap-details").textContent = `Last month: ${recap.previous}, ${recap.finalRp.toLocaleString()} RP. New starting division: ${recap.starting}, ${recap.startingRp.toLocaleString()} RP.`;
      }
    }
    el("recap").hidden = state.recap === "hidden";
    el("ack").hidden = !["review", "error"].includes(state.recap);
    el("ack-ok").hidden = el("ack-fail").hidden = state.recap !== "pending";
    el("ack-status").textContent = { hidden: "", review: "Review the recap before continuing.", pending: "Acknowledging recap.",
      error: "Acknowledgement failed. Continue to retry.", done: "Recap acknowledged." }[state.recap];
  }
  function act(action) { state = SeasonStudy.transition(state, action); draw(); }
  const bind = (id, action) => el(id).addEventListener("click", () => act(action));
  el("restart").addEventListener("click", () => act({ type: "reset", scenario: el("scenario").value }));
  bind("load-ok", { type: "load", result: "success" });
  bind("load-fail", { type: "load", result: "failure" });
  bind("retry", { type: "retry" });
  bind("board-empty", { type: "board", result: "empty" });
  bind("board-full", { type: "board", result: "populated" });
  bind("board-fail", { type: "board", result: "unavailable" });
  bind("ack", { type: "ack" });
  bind("ack-ok", { type: "ackResult", result: "success" });
  bind("ack-fail", { type: "ackResult", result: "failure" });
  draw();
})();
