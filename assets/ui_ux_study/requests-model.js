(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.RequestsModel = api;
})(globalThis, function () {
  const initial = () => [
    { id: "R101", subject: "Account access", priority: "High", status: "Open" },
    { id: "R102", subject: "Export settings", priority: "Low", status: "Open" },
    { id: "R103", subject: "Invoice details", priority: "Medium", status: "Resolved" },
    { id: "R104", subject: "Team invitation", priority: "Medium", status: "Open" },
    { id: "R105", subject: "Report display", priority: "High", status: "Open" },
    { id: "R106", subject: "Profile update", priority: "Low", status: "Resolved" },
  ];
  const rank = { Low: 0, Medium: 1, High: 2 };
  function create() {
    return { rows: initial(), selected: [], filter: "All", sort: "subject", ascending: true, undoIds: [] };
  }
  function visible(state) {
    return state.rows.filter(row => state.filter === "All" || row.status === state.filter).sort((a, b) => {
      const comparison = state.sort === "priority" ? rank[a.priority] - rank[b.priority] :
        a[state.sort].localeCompare(b[state.sort]);
      return comparison ? comparison * (state.ascending ? 1 : -1) : a.id.localeCompare(b.id);
    });
  }
  function transition(state, action) {
    if (action.type === "filter" && ["All", "Open", "Resolved"].includes(action.value)) {
      return { ...state, filter: action.value, selected: [] };
    }
    if (action.type === "sort" && ["subject", "priority", "status"].includes(action.key)) {
      return { ...state, sort: action.key, ascending: state.sort === action.key ? !state.ascending : true };
    }
    const eligible = visible(state).filter(row => row.status === "Open").map(row => row.id);
    if (action.type === "select" && eligible.includes(action.id)) {
      const selected = new Set(state.selected);
      if (action.checked) selected.add(action.id);
      else selected.delete(action.id);
      return { ...state, selected: [...selected] };
    }
    if (action.type === "selectVisible") {
      return { ...state, selected: action.checked ? eligible : [] };
    }
    if (action.type === "resolve" && state.selected.length) {
      const ids = state.selected.filter(id => eligible.includes(id));
      if (!ids.length) return state;
      return {
        ...state, rows: state.rows.map(row => ids.includes(row.id) ? { ...row, status: "Resolved" } : row),
        selected: [], undoIds: ids,
      };
    }
    if (action.type === "undo" && state.undoIds.length) {
      return {
        ...state, rows: state.rows.map(row => state.undoIds.includes(row.id) ? { ...row, status: "Open" } : row),
        selected: [], undoIds: [],
      };
    }
    return state;
  }
  return { create, visible, transition };
});
