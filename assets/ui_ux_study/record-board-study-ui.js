(function () {
  const model = RecordBoardStudy;
  const el = id => document.getElementById(id);
  const buttons = [...document.querySelectorAll("[data-tab]")];
  const tablist = document.querySelector(".record-tabs");
  const wide = window.matchMedia("(min-width: 640px)");
  let layout = "top", orientation = "horizontal";
  let state = model.initial();
  const renderedRows = new Map();
  function updateOrientation() {
    orientation = layout === "sidebar" || layout === "adaptive" && wide.matches ? "vertical" : "horizontal";
    tablist.setAttribute("aria-orientation", orientation);
  }
  function focusTab(index) {
    buttons.forEach((button, i) => { button.tabIndex = i === index ? 0 : -1; });
    buttons[index].focus();
  }
  function row(pair) {
    const wrapper = document.createElement("div"), term = document.createElement("dt"), value = document.createElement("dd");
    wrapper.className = "record-row";
    term.textContent = pair[0];
    value.textContent = pair[1];
    wrapper.append(term, value);
    return wrapper;
  }
  function render() {
    const panel = state.panels[state.tab];
    buttons.forEach(button => {
      const selected = button.dataset.tab === state.tab;
      button.setAttribute("aria-selected", String(selected));
      el("panel-" + button.dataset.tab).hidden = !selected;
    });
    const status = model.message(panel);
    const statusNode = el("board-status-" + state.tab);
    if (statusNode.textContent !== status) statusNode.textContent = status;
    const rows = panel.rows || [];
    const signature = JSON.stringify(rows);
    if (renderedRows.get(state.tab) !== signature) {
      el("record-rows-" + state.tab).replaceChildren(...rows.map(row));
      renderedRows.set(state.tab, signature);
    }
    el("threshold-details").hidden = state.tab !== "Season" || !panel.rows?.length;
  }
  function dispatch(event) {
    const next = model.reduce(state, event);
    if (next === state) return;
    state = next;
    render();
  }
  function load(tab) {
    dispatch({ type: "request", tab });
    const request = state.panels[tab].request, outcome = el("outcome").value;
    setTimeout(() => dispatch({ type: "response", tab, request, outcome }), 450);
  }
  buttons.forEach((button, index) => {
    button.addEventListener("focus", () => {
      buttons.forEach((item, i) => { item.tabIndex = i === index ? 0 : -1; });
    });
    button.addEventListener("keydown", event => {
      const next = model.tabDestination(index, event.key, orientation);
      if (next === null) return;
      event.preventDefault();
      focusTab(next);
    });
    button.addEventListener("click", () => {
      const tab = button.dataset.tab;
      buttons.forEach((item, i) => { item.tabIndex = i === index ? 0 : -1; });
      dispatch({ type: "tab", tab });
      if (state.panels[tab].phase === "idle") load(tab);
    });
  });
  tablist.addEventListener("focusout", event => {
    if (!tablist.contains(event.relatedTarget)) {
      buttons.forEach(button => { button.tabIndex = button.dataset.tab === state.tab ? 0 : -1; });
    }
  });
  el("threshold-rows").replaceChildren(...model.thresholds.map(([name, rp]) => row([name, rp.toLocaleString("en") + " RP"])));
  el("nav-layout").addEventListener("change", () => {
    layout = el("nav-layout").value;
    el("record-layout").setAttribute("data-layout", layout);
    updateOrientation();
  });
  wide.addEventListener("change", updateOrientation);
  document.querySelectorAll("[data-refresh]").forEach(button => {
    button.addEventListener("click", () => load(button.dataset.refresh));
  });
  updateOrientation();
  render();
  load("Mine");
})();
