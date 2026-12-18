const byId = id => document.getElementById(id);
let transaction = TransactionModel.create();
function draw() {
  const phase = transaction.phase;
  byId("selection").disabled = phase !== "ready";
  byId("begin-sale").hidden = phase !== "ready";
  byId("deliver-sale").hidden = phase !== "pending";
  byId("check-sale").hidden = phase !== "uncertain";
  byId("retry-sale").hidden = !["uncertain", "not_found"].includes(phase);
  byId("continue-sale").hidden = !["rejected", "confirmed"].includes(phase);
  byId("late-sale").hidden = transaction.delayed.length === 0;
  byId("selection").querySelectorAll("input").forEach(input => {
    // Keep the submitted selection visible while its outcome is unknown.
    const unresolved = ["pending", "uncertain", "not_found"].includes(phase);
    const available = (unresolved && transaction.request.ids.includes(input.value)) ||
      transaction.server.fish.some(fish => fish.id === input.value);
    input.disabled = !available;
    if (!available) input.checked = false;
  });
  byId("delivery").disabled = phase !== "ready" && phase !== "pending";
  byId("transaction-status").textContent = TransactionModel.message(transaction);
  const server = transaction.server;
  byId("server-view").textContent = `Coins: ${server.coins}. Fish remaining: ${server.fish.length}. Receipts: ${Object.keys(server.receipts).length}.`;
}
function act(action) {
  const next = TransactionModel.transition(transaction, action);
  if (next === transaction) return;
  transaction = next;
  draw();
  byId("transaction-status").focus();
}
byId("begin-sale").addEventListener("click", () => {
  const ids = [...byId("selection").querySelectorAll("input:checked")].map(input => input.value);
  if (!ids.length) {
    byId("transaction-status").textContent = "Select at least one fish first.";
    byId("transaction-status").focus();
    return;
  }
  act({ type: "begin", ids });
});
byId("deliver-sale").addEventListener("click", () => act({ type: "deliver", mode: byId("delivery").value }));
byId("check-sale").addEventListener("click", () => act({ type: "check" }));
byId("retry-sale").addEventListener("click", () => {
  byId("delivery").value = "success";
  act({ type: "retry" });
});
byId("continue-sale").addEventListener("click", () => act({ type: "continue" }));
byId("late-sale").addEventListener("click", () => {
  act({ type: "deliver_late" });
  byId("simulation-status").textContent = "Delayed request processed by the simulated server. Check the client status separately.";
});
byId("reset-sale").addEventListener("click", () => {
  byId("selection").querySelectorAll("input").forEach(input => { input.checked = false; });
  byId("delivery").value = "response_lost";
  byId("simulation-status").textContent = "";
  act({ type: "reset" });
});
draw();
