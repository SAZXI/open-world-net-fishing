(function (root, factory) {
  if (typeof module === "object" && module.exports) module.exports = factory;
  else factory(root.GridStudy, document);
})(globalThis, function (model, doc) {
  let state = model.initial();
  const body = doc.getElementById("grid-body");
  const status = doc.getElementById("grid-status");
  const editButton = doc.getElementById("grid-edit");
  const actions = doc.getElementById("grid-edit-actions");
  const reset = doc.getElementById("grid-reset");
  let activeInput = null;
  const cells = [];
  function focusCell(row, col) {
    cells[state.row][state.col].tabIndex = -1;
    state.row = row;
    state.col = col;
    cells[row][col].tabIndex = 0;
    editButton.disabled = col !== 1;
    cells[row][col].focus();
  }
  function finish(input, save, focus) {
    const { row, col } = state;
    if (!state.editing) return;
    if (save && !model.validQuantity(input.value)) {
      status.textContent = "Enter a whole quantity from 0 to 999.";
      input.setAttribute("aria-invalid", "true");
      input.setAttribute("aria-describedby", "grid-status");
      input.focus();
      return false;
    }
    if (save) state.values[row][col] = String(Number(input.value));
    state.editing = false;
    activeInput = null;
    actions.hidden = true;
    reset.disabled = false;
    editButton.disabled = col !== 1;
    const cell = cells[row][col];
    cell.tabIndex = 0;
    cell.replaceChildren(state.values[row][col]);
    status.textContent = save ? "Quantity saved." : "Edit cancelled.";
    if (focus) cell.focus();
    return true;
  }
  function edit() {
    if (state.col !== 1 || state.editing) return;
    const cell = cells[state.row][state.col];
    const input = doc.createElement("input");
    input.type = "text";
    input.inputMode = "numeric";
    input.maxLength = 3;
    input.value = state.values[state.row][state.col];
    input.setAttribute("aria-label", state.values[state.row][0] + " quantity");
    state.editing = true;
    activeInput = input;
    actions.hidden = false;
    editButton.disabled = true;
    reset.disabled = true;
    cell.tabIndex = -1;
    cell.replaceChildren(input);
    input.addEventListener("input", () => {
      input.removeAttribute("aria-invalid");
      input.removeAttribute("aria-describedby");
      status.textContent = "";
    });
    input.addEventListener("keydown", event => {
      if (event.key === "Escape") { event.preventDefault(); event.stopPropagation(); finish(input, false, true); }
      else if (event.key === "Enter" || event.key === "F2") {
        event.preventDefault(); event.stopPropagation(); finish(input, true, true);
      } else event.stopPropagation();
    });
    input.focus();
    input.select();
  }
  function render() {
    body.replaceChildren();
    cells.length = 0;
    editButton.disabled = state.col !== 1;
    state.values.forEach((values, row) => {
      const tr = doc.createElement("tr");
      const rowCells = [];
      values.forEach((value, col) => {
        const cell = doc.createElement("td");
        cell.textContent = value;
        cell.tabIndex = row === state.row && col === state.col ? 0 : -1;
        if (col === 0) cell.setAttribute("aria-readonly", "true");
        cell.addEventListener("focus", () => {
          if (state.editing) { activeInput?.focus(); return; }
          cells[state.row][state.col].tabIndex = -1;
          state.row = row; state.col = col; cell.tabIndex = 0;
          editButton.disabled = col !== 1;
        });
        cell.addEventListener("click", () => {
          if (!state.editing) focusCell(row, col);
        });
        cell.addEventListener("keydown", event => {
          if (state.editing || event.altKey || event.metaKey) return;
          if (["Enter", "F2"].includes(event.key) && col === 1) {
            event.preventDefault(); edit(); return;
          }
          if (!["ArrowRight", "ArrowLeft", "ArrowUp", "ArrowDown", "Home", "End"].includes(event.key)) return;
          event.preventDefault();
          const next = model.move(row, col, event.key, event.ctrlKey, state.values.length, values.length);
          focusCell(next.row, next.col);
        });
        cell.addEventListener("dblclick", () => { if (col === 1 && !state.editing) { focusCell(row, col); edit(); } });
        rowCells.push(cell);
        tr.appendChild(cell);
      });
      cells.push(rowCells);
      body.appendChild(tr);
    });
  }
  editButton.addEventListener("click", edit);
  doc.getElementById("grid-save").addEventListener("click", () => { if (activeInput) finish(activeInput, true, true); });
  doc.getElementById("grid-cancel").addEventListener("click", () => { if (activeInput) finish(activeInput, false, true); });
  reset.addEventListener("click", () => {
    state = model.initial();
    render();
    status.textContent = "Quantities reset.";
  });
  render();
});
