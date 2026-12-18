const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const BookingModel = require("./booking-model.js");

function setup() {
  const document = { activeElement: null };
  class Element {
    constructor(tag = "") {
      this.tag = tag;
      this.children = [];
      this.handlers = {};
      this.textContent = "";
      this.value = "";
    }
    addEventListener(type, fn) { this.handlers[type] = fn; }
    dispatch(type) { this.handlers[type]?.(); }
    append(...children) { this.children.push(...children); }
    replaceChildren(...children) { this.children = children; }
    focus() { document.activeElement = this; }
    closest(selector) { return selector === '[data-screen="pending"]' && this.screen === "pending" ? this : null; }
  }
  const ids = ["slot-list", "day-filter", "no-slots", "review", "review-details",
    "confirmed-details", "cancel-details", "booking-status", "change", "confirm",
    "check", "manage", "keep", "cancel", "restart", "simulation", "reset"];
  const elements = Object.fromEntries(ids.map(id => [id, new Element(id)]));
  elements["day-filter"].value = "all";
  elements.simulation.value = "ok";
  const screens = Object.fromEntries(["choose", "review", "pending", "unknown", "confirmed", "cancelReview", "canceled"].map(screen => {
    const section = new Element("section");
    section.dataset = { screen };
    section.heading = new Element("h2");
    section.heading.screen = screen;
    return [screen, section];
  }));
  document.getElementById = id => elements[id];
  document.createElement = tag => new Element(tag);
  document.querySelectorAll = () => Object.values(screens);
  document.querySelector = selector => screens[selector.match(/data-screen="([^"]+)"/)[1]].heading;
  const timers = new Map();
  let sequence = 0;
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "booking-ui.js"), "utf8"), {
    document, BookingModel, Intl, Date,
    setTimeout(fn) { timers.set(++sequence, fn); return sequence; },
    clearTimeout(id) { timers.delete(id); },
  });
  const select = index => elements["slot-list"].children[index].children[0].dispatch("change");
  const finish = () => {
    const [id, fn] = timers.entries().next().value;
    timers.delete(id);
    fn();
  };
  return { e: elements, screens, document, select, finish, timers };
}

test("unavailable slot clears selection and feedback clears on a new choice", () => {
  const { e, screens, select, finish } = setup();
  select(0);
  e.review.dispatch("click");
  e.simulation.value = "unavailable";
  e.confirm.dispatch("click");
  finish();
  assert.equal(screens.choose.hidden, false);
  assert.equal(e["slot-list"].children.length, 2);
  assert.equal(e.review.disabled, true);
  assert.match(e["booking-status"].textContent, /no longer available/);
  select(0);
  assert.equal(e["booking-status"].textContent, "");
  assert.equal(e.review.disabled, false);
});
test("date filtering clears an invisible selection", () => {
  const { e, select } = setup();
  select(0);
  e["day-filter"].value = "2027-01-13";
  e["day-filter"].dispatch("change");
  assert.equal(e["slot-list"].children.length, 1);
  assert.equal(e.review.disabled, true);
});
test("unknown outcome leads to status check and cancellation review", () => {
  const { e, screens, select, finish, document } = setup();
  select(1);
  e.review.dispatch("click");
  e.simulation.value = "unknown";
  e.confirm.dispatch("click");
  assert.equal(document.activeElement, screens.pending.heading);
  finish();
  assert.equal(screens.unknown.hidden, false);
  e.check.dispatch("click");
  assert.equal(screens.confirmed.hidden, false);
  assert.match(e["confirmed-details"].textContent, /14:00.*BK-1/);
  e.manage.dispatch("click");
  e.keep.dispatch("click");
  assert.equal(screens.confirmed.hidden, false);
  e.manage.dispatch("click");
  e.cancel.dispatch("click");
  assert.equal(screens.canceled.hidden, false);
});
test("completion does not steal moved focus and reset cancels pending work", () => {
  const { e, screens, select, finish, document, timers } = setup();
  select(0);
  e.review.dispatch("click");
  e.confirm.dispatch("click");
  e.reset.focus();
  finish();
  assert.equal(document.activeElement, e.reset);
  e.reset.dispatch("click");
  select(0);
  e.review.dispatch("click");
  e.confirm.dispatch("click");
  e.reset.dispatch("click");
  assert.equal(timers.size, 0);
  assert.equal(screens.choose.hidden, false);
});

test("the booking status region remains present before updates", () => {
  const html = fs.readFileSync(path.join(__dirname, "booking.html"), "utf8");
  const css = fs.readFileSync(path.join(__dirname, "booking.css"), "utf8");
  assert.match(html, /<p id="booking-status" role="status" aria-atomic="true"><\/p>/);
  assert.doesNotMatch(css, /#booking-status:empty\s*\{[^}]*display\s*:\s*none/);
});
