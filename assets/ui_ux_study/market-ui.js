// Browser adapter for the standalone practice model.
const list = document.getElementById("fish-list");
const sell = document.getElementById("sell");
const status = document.getElementById("status");
const fail = document.getElementById("fail");
const reset = document.getElementById("reset");
let state = MarketModel.createState();
let timer = null;

function renderList() {
  list.replaceChildren();
  for (const fish of state.fish) {
    const label = document.createElement("label");
    label.className = "fish";
    const input = document.createElement("input");
    input.type = "checkbox";
    input.value = fish.id;
    input.addEventListener("change", () => {
      state = MarketModel.transition(state, { type: "select", id: fish.id, checked: input.checked });
      renderSummary(true);
    });
    const name = document.createElement("span");
    name.className = "fish-name";
    name.textContent = `${fish.name} · ${fish.weight} kg`;
    const price = document.createElement("span");
    price.className = "fish-price";
    price.textContent = `${fish.price} coins`;
    label.append(input, name, price);
    list.append(label);
  }
  document.getElementById("empty").hidden = state.fish.length > 0;
}

function renderSummary(selectionChanged = false) {
  const total = state.fish.filter(f => state.selected.includes(f.id)).reduce((sum, f) => sum + f.price, 0);
  document.getElementById("coins").textContent = state.coins.toLocaleString();
  document.getElementById("total").textContent = `Selected ${state.selected.length} · Sale total ${total.toLocaleString()} coins`;
  // Keep the action focusable while a request is pending.
  sell.disabled = state.selected.length === 0;
  sell.setAttribute("aria-disabled", String(Boolean(state.pending) || sell.disabled));
  document.getElementById("activity").hidden = !state.pending;
  for (const input of list.querySelectorAll("input")) {
    input.checked = state.selected.includes(input.value);
    input.disabled = Boolean(state.pending);
  }
  status.textContent = selectionChanged
    ? `${state.selected.length} fish selected. Total ${total.toLocaleString()} coins.`
    : state.message;
}

sell.addEventListener("click", () => {
  const next = MarketModel.transition(state, { type: "begin" });
  if (next === state) return;
  state = next;
  const shouldFail = fail.checked;
  renderSummary();
  timer = setTimeout(() => {
    timer = null;
    const returnFocus = document.activeElement === document.body || document.activeElement === sell;
    state = MarketModel.transition(state, { type: "resolve", ok: !shouldFail });
    renderList();
    renderSummary();
    if (returnFocus && !shouldFail) status.focus();
    else if (shouldFail && document.activeElement === document.body) sell.focus();
  }, 650);
});

reset.addEventListener("click", () => {
  if (timer !== null) clearTimeout(timer);
  timer = null;
  state = MarketModel.transition(state, { type: "reset" });
  fail.checked = false;
  renderList();
  renderSummary();
});

renderList();
renderSummary();
