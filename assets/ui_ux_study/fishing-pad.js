"use strict";

// Teaching model. Button mappings and game states are proposals.
(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.FishingPad = api;
})(globalThis, function () {
  const buttons = ["A", "B", "Y", "Up", "Down"];
  const phases = ["idle", "soaking", "challenge", "hauling"];
  const fish = [
    { id: "sardine", name: "Sardine", rare: false },
    { id: "snapper", name: "Snapper", rare: false },
    { id: "moonfin", name: "Moonfin", rare: true },
  ];
  class FishingPad {
    constructor() {
      this.connected = false;
      this.held = new Set();
      this.phase = "idle";
      this.screen = "play";
      this.focus = null;
      this.rareOnly = false;
      this.detail = null;
      this.returnFocus = null;
      this.events = [];
    }
    log(message) { this.events.push(message); }
    controls() {
      if (this.screen === "book") {
        return ["filter", ...fish.filter(f => !this.rareOnly || f.rare).map(f => f.id), "close"];
      }
      if (this.screen === "detail") return ["back"];
      return [];
    }
    connect(input = []) {
      this.validate(input);
      this.connected = true;
      this.held = new Set(input);
      this.log("Connected. Held buttons are treated as already down.");
    }
    disconnect() {
      this.connected = false;
      this.held.clear();
      this.log("Disconnected. No action was triggered.");
    }
    validate(input) {
      if (!Array.isArray(input) || input.some(b => !buttons.includes(b)) || new Set(input).size !== input.length) {
        throw new Error("Invalid button snapshot");
      }
    }
    setPhase(phase) {
      if (!phases.includes(phase)) throw new Error("Invalid fishing phase");
      this.phase = phase;
    }
    openBook() {
      if (this.screen !== "play") return;
      this.screen = "book";
      this.focus = this.controls()[0];
      this.log("Fish book opened. Gameplay actions are suspended.");
    }
    closeBook() {
      this.screen = "play";
      this.focus = null;
      this.detail = null;
      this.returnFocus = null;
      this.log("Fish book closed. Gameplay input restored.");
    }
    closeDetail() {
      this.screen = "book";
      this.focus = this.controls().includes(this.returnFocus) ? this.returnFocus : "filter";
      this.detail = null;
      this.returnFocus = null;
      this.log("Returned to fish book.");
    }
    setRareOnly(value) {
      this.rareOnly = Boolean(value);
      if (this.screen === "detail" && this.rareOnly && !fish.find(f => f.id === this.detail)?.rare) {
        this.closeDetail();
      }
      if (this.screen === "book" && !this.controls().includes(this.focus)) this.focus = "filter";
    }
    dispatch(button) {
      if (this.screen === "play") {
        if (button === "Y") this.openBook();
        else if (button === "B" && this.phase !== "idle") {
          this.phase = "idle";
          this.log("Cast cancelled.");
        } else if (button === "A") {
          this.phase = ({ idle: "soaking", soaking: "challenge", challenge: "hauling", hauling: "idle" })[this.phase];
          this.log("Fishing action: " + this.phase);
        }
        return;
      }
      if (this.screen === "detail") {
        if (button === "B" || button === "A") this.closeDetail();
        return;
      }
      const controls = this.controls();
      if (button === "B") { this.closeBook(); return; }
      if (button === "Up" || button === "Down") {
        const index = controls.indexOf(this.focus);
        this.focus = controls[(index + (button === "Down" ? 1 : -1) + controls.length) % controls.length];
      } else if (button === "A") {
        if (this.focus === "close") this.closeBook();
        else if (this.focus === "filter") {
          this.setRareOnly(!this.rareOnly);
          this.log(this.rareOnly ? "Rare fish filter on." : "Rare fish filter off.");
        } else if (controls.includes(this.focus)) {
          this.returnFocus = this.focus;
          this.detail = this.focus;
          this.screen = "detail";
          this.focus = "back";
          this.log("Opened " + this.detail + " details.");
        }
      }
    }
    sample(input) {
      this.validate(input);
      if (!this.connected) return;
      const fresh = buttons.filter(b => input.includes(b) && !this.held.has(b));
      this.held = new Set(input);
      // One action per sample. Simultaneous lower-priority edges are consumed.
      const action = ["B", "Y", "A", "Up", "Down"].find(b => fresh.includes(b));
      if (action) this.dispatch(action);
    }
  }
  return { FishingPad, buttons, fish, phases };
});
