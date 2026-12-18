(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.BookingModel = api;
})(globalThis, function () {
  const slots = [
    { id: "a", iso: "2027-01-12T09:00:00+08:00" },
    { id: "b", iso: "2027-01-12T14:00:00+08:00" },
    { id: "c", iso: "2027-01-13T10:30:00+08:00" },
  ];
  function create() {
    return { screen: "choose", available: slots.map(s => s.id), selected: null,
      request: null, booking: null, sequence: 0, message: "" };
  }
  function transition(s, action) {
    switch (action.type) {
      case "select":
        return s.screen === "choose" && s.available.includes(action.id)
          ? { ...s, selected: action.id, message: "" } : s;
      case "clear":
        return s.screen === "choose" ? { ...s, selected: null } : s;
      case "review":
        return s.screen === "choose" && s.available.includes(s.selected)
          ? { ...s, screen: "review", message: "" } : s;
      case "change":
        return s.screen === "review" ? { ...s, screen: "choose", message: "" } : s;
      case "submit":
        return s.screen === "review" && s.available.includes(s.selected)
          ? { ...s, screen: "pending", sequence: s.sequence + 1,
            request: { id: s.sequence + 1, slot: s.selected }, message: "Confirming your appointment." } : s;
      case "resolve": {
        if (s.screen !== "pending" || action.id !== s.request.id ||
            !["ok", "unavailable", "unknown"].includes(action.mode)) return s;
        if (action.mode === "unavailable") {
          return { ...s, screen: "choose", available: s.available.filter(id => id !== s.request.slot),
            selected: null, request: null, message: "That time is no longer available. Choose another time." };
        }
        const booking = { slot: s.request.slot, reference: "BK-" + s.request.id };
        return { ...s, booking, screen: action.mode === "unknown" ? "unknown" : "confirmed",
          request: action.mode === "unknown" ? s.request : null,
          message: action.mode === "unknown" ? "We could not verify the result. Check booking status before trying again." : "Appointment confirmed." };
      }
      case "check":
        return s.screen === "unknown" && s.booking
          ? { ...s, screen: "confirmed", request: null, message: "Appointment confirmed." } : s;
      case "cancelReview":
        return s.screen === "confirmed" ? { ...s, screen: "cancelReview", message: "" } : s;
      case "keep":
        return s.screen === "cancelReview" ? { ...s, screen: "confirmed", message: "" } : s;
      case "cancel":
        return s.screen === "cancelReview"
          ? { ...s, screen: "canceled", booking: null, selected: null, message: "Appointment canceled." } : s;
      case "restart":
        return s.screen === "canceled" ? { ...s, screen: "choose", message: "" } : s;
      default: return s;
    }
  }
  return { slots, create, transition };
});
