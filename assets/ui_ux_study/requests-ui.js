const byId = id => document.getElementById(id);
let state = RequestsModel.create();
const sorts = [...document.querySelectorAll("[data-sort]")];
function updateSelection() {
  const eligible = RequestsModel.visible(state).filter(row => row.status === "Open").length;
  byId("all").disabled = eligible === 0;
  byId("all").checked = eligible > 0 && state.selected.length === eligible;
  byId("all").indeterminate = state.selected.length > 0 && state.selected.length < eligible;
  byId("selection").textContent = `${state.selected.length} selected · ${RequestsModel.visible(state).length} visible`;
  byId("resolve").disabled = state.selected.length === 0;
  byId("undo").disabled = state.undoIds.length === 0;
}
function renderRows() {
  const body = byId("rows");
  body.replaceChildren();
  for (const row of RequestsModel.visible(state)) {
    const tr = document.createElement("tr");
    const selectCell = document.createElement("td");
    const check = document.createElement("input");
    check.type = "checkbox";
    check.dataset.id = row.id;
    check.setAttribute("aria-label", `Select ${row.subject}, ${row.id}`);
    check.disabled = row.status !== "Open";
    check.checked = state.selected.includes(row.id);
    check.addEventListener("change", () => {
      state = RequestsModel.transition(state, { type: "select", id: row.id, checked: check.checked });
      updateSelection();
    });
    selectCell.append(check);
    tr.append(selectCell);
    const subject = document.createElement("th");
    subject.scope = "row";
    subject.textContent = `${row.subject} · ${row.id}`;
    tr.append(subject);
    for (const value of [row.priority, row.status]) {
      const td = document.createElement("td");
      td.textContent = value;
      tr.append(td);
    }
    body.append(tr);
  }
  for (const button of sorts) {
    const head = byId(`head-${button.dataset.sort}`);
    if (state.sort === button.dataset.sort) head.setAttribute("aria-sort", state.ascending ? "ascending" : "descending");
    else head.removeAttribute("aria-sort");
  }
  updateSelection();
}
byId("filter").addEventListener("change", event => {
  const hadSelection = state.selected.length > 0;
  state = RequestsModel.transition(state, { type: "filter", value: event.target.value });
  renderRows();
  if (hadSelection) byId("request-status").textContent = "Selection cleared when the filter changed.";
});
for (const button of sorts) button.addEventListener("click", () => {
  state = RequestsModel.transition(state, { type: "sort", key: button.dataset.sort });
  renderRows();
});
byId("all").addEventListener("change", event => {
  state = RequestsModel.transition(state, { type: "selectVisible", checked: event.target.checked });
  for (const check of byId("rows").querySelectorAll("input")) {
    check.checked = state.selected.includes(check.dataset.id);
  }
  updateSelection();
});
byId("resolve").addEventListener("click", () => {
  const count = state.selected.length;
  state = RequestsModel.transition(state, { type: "resolve" });
  renderRows();
  byId("request-status").textContent = `${count} requests resolved. You can undo this action.`;
  byId("request-status").focus();
});
byId("undo").addEventListener("click", () => {
  state = RequestsModel.transition(state, { type: "undo" });
  renderRows();
  byId("request-status").textContent = "Last resolution undone.";
  byId("request-status").focus();
});
renderRows();
