(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.QuestReview = api;
})(globalThis, function () {
  const required = 3;
  function create() {
    return {
      revision: 0, completed: false,
      bag: [
        { id: "p1", species: "Perch", value: 12, weight: 0.8, mutated: false },
        { id: "p2", species: "Perch", value: 16, weight: 1.1, mutated: false },
        { id: "p3", species: "Perch", value: 20, weight: 1.3, mutated: false },
        { id: "p4", species: "Perch", value: 90, weight: 1.6, mutated: true },
      ],
    };
  }
  function matches(state) {
    return state.bag.filter(f => f.species === "Perch").sort((a, b) =>
      Number(a.mutated) - Number(b.mutated) || a.value - b.value ||
      a.weight - b.weight || a.id.localeCompare(b.id));
  }
  function preview(state) {
    if (state.completed) return { status: "complete" };
    const eligible = matches(state);
    if (eligible.length < required) return { status: "missing", count: eligible.length, required };
    const fish = eligible.slice(0, required);
    const selected = new Set(fish.map(f => f.id));
    return { status: "ready", revision: state.revision, fish: fish.map(f => ({ ...f })),
      retainedMutated: state.bag.filter(f => f.mutated && !selected.has(f.id) && f.species === "Perch").length };
  }
  // The simulated authority recomputes selection. The client sends only the revision.
  function confirm(state, revision) {
    if (state.completed) return { state, status: "complete" };
    if (revision !== state.revision) return { state, status: "stale" };
    const review = preview(state);
    if (review.status !== "ready") return { state, status: "missing" };
    const selected = new Set(review.fish.map(f => f.id));
    return { status: "success", state: { ...state, completed: true, revision: state.revision + 1,
      bag: state.bag.filter(f => !selected.has(f.id)) }, coins: 3250, xp: 45 };
  }
  function removeFish(state) {
    if (state.completed) return state;
    const first = matches(state).find(f => !f.mutated);
    if (!first) return state;
    return { ...state, revision: state.revision + 1, bag: state.bag.filter(f => f.id !== first.id) };
  }
  return { create, preview, confirm, removeFish };
});
