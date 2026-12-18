const element = id => document.getElementById(id);
let state = ConversationModel.create();
function line(speaker, message) {
  const item = document.createElement("li");
  item.textContent = `${speaker}: ${message}`;
  element("transcript").append(item);
}
function renderChoices() {
  const container = element("choices");
  container.replaceChildren();
  for (const choice of ConversationModel.choices(state)) {
    const button = document.createElement("button");
    button.type = "button";
    button.textContent = choice;
    button.addEventListener("click", () => {
      line("You", choice);
      element("reply").value = "";
      apply({ type: "input", value: choice, fail: element("failure").checked });
      if (state.step === "done" || state.step === "canceled") element("restart").focus();
      else container.firstElementChild.focus();
    });
    container.append(button);
  }
  container.parentElement.hidden = container.children.length === 0;
}
function apply(event) {
  const next = ConversationModel.transition(state, event);
  if (next === state) return;
  state = next;
  line("Assistant", state.message);
  const ended = state.step === "done" || state.step === "canceled";
  element("reply").disabled = ended;
  element("send").disabled = ended;
  element("silence").disabled = ended;
  renderChoices();
}
element("reply-form").addEventListener("submit", event => {
  event.preventDefault();
  const value = element("reply").value.trim();
  if (!value) return;
  line("You", value);
  element("reply").value = "";
  apply({ type: "input", value, fail: element("failure").checked });
  if (state.step === "done" || state.step === "canceled") element("restart").focus();
});
element("silence").addEventListener("click", () => {
  apply({ type: "silence" });
  if (state.step === "done" || state.step === "canceled") element("restart").focus();
});
element("restart").addEventListener("click", () => {
  state = ConversationModel.transition(state, { type: "reset" });
  element("transcript").replaceChildren();
  element("reply").value = "";
  element("reply").disabled = false;
  element("send").disabled = false;
  element("silence").disabled = false;
  element("failure").checked = false;
  line("Assistant", state.message);
  renderChoices();
  element("reply").focus();
});
line("Assistant", state.message);
renderChoices();
