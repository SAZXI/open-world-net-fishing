(function () {
  const model = ImportModel, el = id => document.getElementById(id);
  let state = model.create(), lastHeader = null;
  function cell(tag, value) {
    const node = document.createElement(tag);
    node.textContent = value;
    return node;
  }
  function render() {
    for (const screen of ["edit", "review", "done"]) el(screen + "-screen").hidden = state.screen !== screen;
    el("done-screen").hidden = !["done", "undone"].includes(state.screen);
    el("import-status").textContent = state.message || "";
    el("inventory-view").replaceChildren(...state.inventory.map(i => cell("li", `${i.code} · ${i.name} · ${i.quantity}`)));
    if (state.screen === "review") {
      const { items, errors } = state.review;
      el("review-summary").textContent = errors.length
        ? `${state.review.recordCount} records checked. Correct all errors before importing.`
        : `Import ${items.length} new records. Existing records will remain unchanged.`;
      const byRecord = new Map();
      for (const error of errors) {
        if (!byRecord.has(error.record)) byRecord.set(error.record, []);
        byRecord.get(error.record).push(error.message);
      }
      el("import-errors").replaceChildren(...[...byRecord].map(([record, messages]) => {
        const item = document.createElement("li");
        item.append(cell("span", `Record ${record} · ${messages.join(" ")} `));
        const edit = cell("button", `Edit record ${record}`);
        edit.type = "button";
        edit.className = "secondary";
        edit.addEventListener("click", () => {
          const range = model.recordRange(el("csv").value, record);
          act({ type: "edit" });
          el("csv").focus();
          el("csv").setSelectionRange(range.start, range.end);
        });
        item.append(edit);
        return item;
      }));
      el("preview-rows").replaceChildren(...items.map(i => {
        const tr = document.createElement("tr");
        tr.append(cell("td", i.record), cell("td", i.code), cell("td", i.name), cell("td", i.rawQuantity || "Empty"));
        return tr;
      }));
      el("commit-import").disabled = errors.length > 0;
    }
    if (["done", "undone"].includes(state.screen)) {
      el("result-title").textContent = state.screen === "done" ? "Import complete" : "Import undone";
      el("result-summary").textContent = state.screen === "done"
        ? `${state.receipt.items.length} records added.` : "The imported records were removed.";
      el("undo-import").hidden = state.screen !== "done";
    }
  }
  function act(action) {
    const previous = state.screen;
    state = model.transition(state, action);
    render();
    if (previous !== state.screen) {
      if (state.screen === "edit") el("csv").focus();
      else if (state.screen === "review") el("review-screen").querySelector("h2").focus();
      else el("result-title").focus();
    } else if (state.message) el("import-status").focus();
  }
  el("inspect").addEventListener("click", () => {
    try {
      const [header] = model.parseCSV(el("csv").value);
      const signature = JSON.stringify(header);
      const previous = Object.fromEntries(model.fields.map(f => [f, el("map-" + f).value]));
      for (const field of model.fields) {
        const select = el("map-" + field);
        const blank = cell("option", "Choose column");
        blank.value = "";
        select.replaceChildren(blank, ...header.map((name, i) => {
          const option = cell("option", `${i + 1} · ${name || "Unnamed"}`);
          option.value = String(i);
          return option;
        }));
        select.value = signature === lastHeader ? previous[field] : "";
      }
      lastHeader = signature;
      el("mapping").hidden = false;
      el("import-status").textContent = `${header.length} columns found. Match each required field.`;
      el("map-code").focus();
    } catch (error) {
      el("mapping").hidden = true;
      el("import-status").textContent = error.message;
      el("import-status").focus();
    }
  });
  el("csv").addEventListener("input", () => {
    el("mapping").hidden = true;
    el("import-status").textContent = "";
  });
  el("review-import").addEventListener("click", () => {
    const mapping = Object.fromEntries(model.fields.map(f => {
      const value = el("map-" + f).value;
      return [f, value === "" ? -1 : Number(value)];
    }));
    act({ type: "review", text: el("csv").value, mapping });
  });
  el("edit-import").addEventListener("click", () => act({ type: "edit" }));
  el("commit-import").addEventListener("click", () => act({ type: "commit" }));
  el("undo-import").addEventListener("click", () => act({ type: "undo" }));
  el("new-import").addEventListener("click", () => {
    lastHeader = null;
    el("mapping").hidden = true;
    act({ type: "new" });
  });
  el("change-inventory").addEventListener("click", () => {
    act({ type: "external_change" });
    el("import-status").textContent = "Inventory revision changed.";
  });
  el("reset-import").addEventListener("click", () => {
    state = model.create();
    lastHeader = null;
    el("mapping").hidden = true;
    render();
    el("csv").focus();
  });
  render();
})();
