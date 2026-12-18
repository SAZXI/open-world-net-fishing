const study = id => document.getElementById(id);
let market = MarketModel.createState();
let saleTimer = null;
function drawRows() {
  const list = study("redesign-list");
  list.replaceChildren();
  for (const fish of market.fish) {
    const label = document.createElement("label");
    label.className = "redesign-fish";
    const check = document.createElement("input");
    check.type = "checkbox";
    check.value = fish.id;
    check.checked = market.selected.includes(fish.id);
    check.addEventListener("change", () => {
      market = MarketModel.transition(market, { type: "select", id: fish.id, checked: check.checked });
      drawSummary();
    });
    const name = document.createElement("span");
    name.textContent = `${fish.name} · ${fish.weight} kg`;
    const price = document.createElement("span");
    price.className = "price";
    price.textContent = `${fish.price} coins`;
    label.append(check, name, price);
    list.append(label);
  }
}
function drawSummary() {
  const total = market.fish.filter(fish => market.selected.includes(fish.id))
    .reduce((sum, fish) => sum + fish.price, 0);
  study("balance").textContent = `Coins ${market.coins.toLocaleString()}`;
  study("bag-count").textContent = `${market.fish.length} fish in bag`;
  const summary = `${market.selected.length} selected · ${total.toLocaleString()} coins`;
  if (study("selection-total").textContent !== summary) study("selection-total").textContent = summary;
  study("redesign-empty").hidden = market.fish.length > 0;
  study("sell-selected").disabled = Boolean(market.pending) || !market.selected.length;
  study("sell-all").disabled = Boolean(market.pending) || !market.fish.length;
  study("redesign-list").querySelectorAll("input").forEach(input => { input.disabled = Boolean(market.pending); });
}
function startSale(all = false) {
  const next = MarketModel.transition(market, { type: all ? "beginAll" : "begin" });
  if (next === market) return;
  market = next;
  const previousIndex = market.fish.findIndex(fish => market.pending.includes(fish.id));
  const reject = study("reject-sale").checked;
  drawSummary();
  study("redesign-status").textContent = market.message;
  study("redesign-status").focus();
  saleTimer = setTimeout(() => {
    saleTimer = null;
    const restoreFocus = document.activeElement === study("redesign-status") && !study("market-panel").hidden;
    market = MarketModel.transition(market, { type: "resolve", ok: !reject });
    drawRows();
    drawSummary();
    study("redesign-status").textContent = market.message;
    if (restoreFocus) {
      const id = MarketModel.focusAfterSale(market.fish, market.selected, previousIndex);
      const input = [...study("redesign-list").querySelectorAll("input")].find(item => item.value === id);
      (input || study("close-market")).focus();
    }
  }, 650);
}
study("sell-selected").addEventListener("click", () => startSale());
study("sell-all").addEventListener("click", () => {
  const total = market.fish.reduce((sum, fish) => sum + fish.price, 0);
  study("confirm-description").textContent = `Sell all ${market.fish.length} fish for ${total.toLocaleString()} coins?`;
  study("confirm-all").returnValue = "";
  study("confirm-all").showModal();
});
study("confirm-all").addEventListener("close", () => {
  if (study("confirm-all").returnValue !== "confirm") return;
  startSale(true);
});
study("close-market").addEventListener("click", () => {
  study("market-panel").hidden = true;
  study("open-market").hidden = false;
  study("open-market").focus();
});
study("open-market").addEventListener("click", () => {
  study("market-panel").hidden = false;
  study("open-market").hidden = true;
  study("close-market").focus();
});
study("reset-study").addEventListener("click", () => {
  if (saleTimer !== null) clearTimeout(saleTimer);
  saleTimer = null;
  market = MarketModel.createState();
  study("reject-sale").checked = false;
  study("redesign-status").textContent = "Exercise reset.";
  drawRows();
  drawSummary();
});
drawRows();
drawSummary();
