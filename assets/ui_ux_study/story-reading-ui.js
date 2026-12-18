(() => {
  const el = id => document.getElementById(id);
  let state = StoryReading.create();
  function draw() {
    const line = StoryReading.lines[state.index];
    el("scene").dataset.layout = state.layout;
    el("scene").dataset.size = state.size;
    el("progress").textContent = `Line ${state.index + 1} of ${StoryReading.lines.length}`;
    el("speaker").textContent = line.speaker;
    el("role").textContent = line.role;
    el("dialogue").textContent = line.text;
    el("previous").disabled = state.index === 0;
    el("next").textContent = state.index === StoryReading.lines.length - 1 ? "Finish" : "Next";
    el("reading").hidden = state.phase !== "reading";
    el("confirmation").hidden = state.phase !== "confirmSkip";
    el("result").hidden = !["complete", "skipped"].includes(state.phase);
    el("result-title").textContent = state.phase === "skipped" ? "Preview skipped" : "Preview complete";
  }
  function act(action, focus) {
    const next = StoryReading.transition(state, action);
    if (next === state) return;
    state = next;
    draw();
    if (focus) {
      const destination = state.phase === "complete" || state.phase === "skipped" ? "result-title" : focus;
      el(destination).focus();
    }
  }
  for (const type of ["layout", "size"]) {
    el(type).addEventListener("change", event => act({ type, value: event.target.value }));
  }
  for (const [id, type, focus] of [
    ["previous", "previous", "speaker"], ["next", "next", "speaker"],
    ["skip", "skip", "skip-title"], ["cancel", "cancel", "skip"],
    ["confirm-skip", "confirmSkip", "result-title"], ["replay", "replay", "speaker"],
  ]) el(id).addEventListener("click", () => act({ type }, focus));
  draw();
})();
