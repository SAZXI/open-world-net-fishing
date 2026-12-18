(function () {
  const byId = id => document.getElementById(id);
  let state = AnnouncementStudy.initial(byId("mode").value);
  function render() {
    byId("progress").value = state.percent;
    byId("progress").textContent = `${state.percent}%`;
    for (const channel of ["status", "alert"]) {
      if (byId(channel).textContent !== state[channel]) byId(channel).textContent = state[channel];
    }
    byId("log").replaceChildren(...state.writes.map(write => {
      const item = document.createElement("li");
      item.textContent = `${write.channel} · ${write.message || "(cleared)"}`;
      return item;
    }));
  }
  function dispatch(event) {
    state = AnnouncementStudy.reduce(state, event);
    render();
  }
  for (const type of ["start", "advance", "urgent", "reset"]) {
    byId(type).addEventListener("click", () => dispatch({ type }));
  }
  byId("mode").addEventListener("change", () => dispatch({ type: "mode", value: byId("mode").value }));
  render();
})();
