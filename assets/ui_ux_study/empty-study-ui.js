(function () {
  const model = EmptyStudy;
  let state = model.initial();
  const byId = id => document.getElementById(id);
  const query = byId("query"), scenario = byId("scenario"), recover = byId("recover");
  const messages = {
    idle: "Load your collection to see fish.",
    loading: "Loading your collection…",
    error: "The collection could not be loaded. Check your connection and try again.",
    forbidden: "You do not have access to this collection.",
    empty: "Your collection has no fish yet.",
    "no-match": "No fish match this search.",
    results: "Fish found.",
  };
  const actions = { load: "Load collection", retry: "Try again", access: "Show access help",
    browse: "Explore fish", clear: "Clear search" };
  function render() {
    const view = model.view(state);
    const message = view.kind === "results" ? `${view.items.length} fish found.` : messages[view.kind];
    if (byId("message").textContent !== message) byId("message").textContent = message;
    byId("items").replaceChildren(...view.items.map(name => {
      const li = document.createElement("li");
      li.textContent = name;
      return li;
    }));
    recover.hidden = !view.action;
    recover.textContent = view.action ? actions[view.action] : "";
    byId("access-help").hidden = true;
  }
  function dispatch(event) {
    state = model.reduce(state, event);
    render();
  }
  function load(outcome) {
    dispatch({ type: "request", outcome: outcome === "empty" ? "success" : outcome });
    const request = state.request;
    setTimeout(() => dispatch({ type: "response", request,
      items: outcome === "empty" ? [] : ["River trout", "Bluefin tuna", "Reef snapper"] }), 350);
  }
  byId("load").addEventListener("click", () => load(scenario.value));
  query.addEventListener("input", () => dispatch({ type: "query", value: query.value }));
  recover.addEventListener("click", () => {
    const action = model.view(state).action;
    if (action === "clear") {
      query.value = "";
      dispatch({ type: "clear" });
      query.focus();
    } else if (action === "access") {
      byId("access-help").hidden = false;
      byId("access-help").focus();
    } else if (action === "browse") {
      byId("load").focus();
      query.value = "";
      dispatch({ type: "clear" });
      load("success");
    } else if (action === "retry") {
      byId("load").focus();
      load("success");
    } else if (action === "load") {
      byId("load").focus();
      load(scenario.value);
    }
  });
  render();
})();
