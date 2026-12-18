(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.ConversationModel = api;
})(globalThis, function () {
  function prompt(state) {
    if (state.step === "day") return "Which day works for you, Monday or Tuesday?";
    if (state.step === "time") return "Would you prefer morning or afternoon?";
    if (state.step === "confirm") return `Book ${state.day} in the ${state.time}? Say yes, no or cancel.`;
    if (state.step === "done") return "Appointment booked.";
    return "Booking canceled.";
  }
  function create() {
    return { step: "day", day: null, time: null, misses: 0, message: "Which day works for you, Monday or Tuesday?" };
  }
  function choices(state) {
    const byStep = {
      day: ["Monday", "Tuesday"],
      time: ["Morning", "Afternoon"],
      confirm: ["Yes", "No"],
    };
    return byStep[state.step] ? [...byStep[state.step], "Repeat", "Cancel"] : [];
  }
  function transition(state, event) {
    if (event.type === "reset") return create();
    if (state.step === "done" || state.step === "canceled") return state;
    const reply = (changes, message) => ({ ...state, ...changes, message });
    if (event.type === "input" && String(event.value).trim().toLowerCase() === "cancel") {
      return reply({ step: "canceled", misses: 0 }, "Booking canceled.");
    }
    if (event.type === "input" && String(event.value).trim().toLowerCase() === "repeat") {
      return reply({ misses: 0 }, prompt(state));
    }
    const value = event.type === "input" ? String(event.value).trim().toLowerCase() : "";
    if (state.step === "day" && ["monday", "tuesday"].includes(value)) {
      const next = { ...state, step: "time", day: value[0].toUpperCase() + value.slice(1), misses: 0 };
      return { ...next, message: prompt(next) };
    }
    if (state.step === "time" && ["morning", "afternoon"].includes(value)) {
      const next = { ...state, step: "confirm", time: value, misses: 0 };
      return { ...next, message: prompt(next) };
    }
    if (state.step === "confirm" && value === "yes") {
      if (event.fail) return reply({ misses: 0 }, "The practice booking failed. No appointment was created. Say yes to retry or cancel.");
      return reply({ step: "done", misses: 0 }, "Appointment booked.");
    }
    if (state.step === "confirm" && value === "no") {
      const next = { step: "day", day: null, time: null, misses: 0 };
      return { ...next, message: `Let’s choose again. ${prompt(next)}` };
    }
    if (event.type !== "input" && event.type !== "silence") return state;
    const misses = state.misses + 1;
    if (misses >= 3) return reply({ step: "canceled", misses }, "Booking ended. You can restart or use the text controls.");
    const message = event.type === "silence" ? "Take your time. " :
      misses === 1 ? "I didn’t understand. " : "Here are the available choices. ";
    return reply({ misses }, message + prompt(state));
  }
  return { create, transition, prompt, choices };
});
