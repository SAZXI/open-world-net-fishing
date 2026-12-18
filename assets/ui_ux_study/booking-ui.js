const bookingEl = id => document.getElementById(id);
let bookingState = BookingModel.create();
let bookingTimer = null;
const dateFormat = new Intl.DateTimeFormat("en-GB", {
  timeZone: "Asia/Manila", weekday: "long", day: "numeric", month: "long", year: "numeric",
});
const timeFormat = new Intl.DateTimeFormat("en-GB", {
  timeZone: "Asia/Manila", hour: "numeric", minute: "2-digit", hourCycle: "h23",
});
function slotText(id) {
  const slot = BookingModel.slots.find(s => s.id === id);
  if (!slot) return "";
  const date = new Date(slot.iso);
  return dateFormat.format(date) + " at " + timeFormat.format(date) + " · Manila time";
}
function renderStatus() {
  const status = bookingEl("booking-status");
  if (status.textContent !== bookingState.message) status.textContent = bookingState.message;
}
function renderSlots() {
  const list = bookingEl("slot-list");
  const day = bookingEl("day-filter").value;
  const visible = BookingModel.slots.filter(s => bookingState.available.includes(s.id) &&
    (day === "all" || s.iso.startsWith(day)));
  list.replaceChildren();
  for (const slot of visible) {
    const label = document.createElement("label");
    label.className = "booking-slot";
    const radio = document.createElement("input");
    radio.type = "radio";
    radio.name = "appointment-time";
    radio.value = slot.id;
    radio.checked = bookingState.selected === slot.id;
    radio.addEventListener("change", () => {
      bookingState = BookingModel.transition(bookingState, { type: "select", id: slot.id });
      bookingEl("review").disabled = !bookingState.selected;
      renderStatus();
    });
    const name = document.createElement("span");
    name.textContent = slotText(slot.id);
    label.append(radio, name);
    list.append(label);
  }
  const empty = bookingEl("no-slots");
  empty.hidden = visible.length > 0;
  empty.textContent = bookingState.available.length
    ? "No times are available for this date. Choose another date."
    : "No appointment times remain in this practice. Reset to try again.";
  bookingEl("review").disabled = !bookingState.selected;
}
function renderBooking(focusHeading = false) {
  document.querySelectorAll("[data-screen]").forEach(section => {
    section.hidden = section.dataset.screen !== bookingState.screen;
  });
  if (bookingState.screen === "choose") renderSlots();
  const detail = slotText(bookingState.booking?.slot || bookingState.selected);
  bookingEl("review-details").textContent = detail;
  const confirmation = detail + (bookingState.booking ? " · Reference " + bookingState.booking.reference : "");
  bookingEl("confirmed-details").textContent = confirmation;
  bookingEl("cancel-details").textContent = confirmation;
  renderStatus();
  if (focusHeading) document.querySelector('[data-screen="' + bookingState.screen + '"] h2').focus();
}
function bookingAction(type) {
  const next = BookingModel.transition(bookingState, { type });
  if (next === bookingState) return;
  bookingState = next;
  renderBooking(true);
}
bookingEl("day-filter").addEventListener("change", () => {
  const day = bookingEl("day-filter").value;
  const selected = BookingModel.slots.find(s => s.id === bookingState.selected);
  if (selected && day !== "all" && !selected.iso.startsWith(day)) {
    bookingState = BookingModel.transition(bookingState, { type: "clear" });
  }
  renderSlots();
});
for (const [id, action] of Object.entries({
  review: "review", change: "change", check: "check", manage: "cancelReview",
  keep: "keep", cancel: "cancel", restart: "restart",
})) bookingEl(id).addEventListener("click", () => bookingAction(action));
bookingEl("confirm").addEventListener("click", () => {
  bookingAction("submit");
  if (bookingState.screen !== "pending" || bookingTimer !== null) return;
  const id = bookingState.request.id;
  const mode = bookingEl("simulation").value;
  bookingTimer = setTimeout(() => {
    bookingTimer = null;
    const moveFocus = Boolean(document.activeElement?.closest('[data-screen="pending"]'));
    bookingState = BookingModel.transition(bookingState, { type: "resolve", id, mode });
    if (bookingState.screen === "choose") bookingEl("day-filter").value = "all";
    renderBooking(moveFocus);
  }, 650);
});
bookingEl("reset").addEventListener("click", () => {
  if (bookingTimer !== null) clearTimeout(bookingTimer);
  bookingTimer = null;
  bookingState = BookingModel.create();
  bookingEl("day-filter").value = "all";
  bookingEl("simulation").value = "ok";
  renderBooking(true);
});
renderBooking();
