(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.MenuOwnership = api;
})(globalThis, function () {
  "use strict";
  // Simplified source-path model for unprocessed B, T, Escape, P and F.
  // The exclusive policy is a design proposal.
  class MenuOwnership {
    constructor(policy) {
      if (!["source", "exclusive"].includes(policy)) throw new Error("Invalid policy");
      this.policy = policy;
      this.book = false;
      this.tasks = false;
      this.photo = false;
      this.auto = false;
      this.events = [];
    }
    visible() {
      if (this.photo) return ["Photo"];
      return [...(this.book ? ["Fish Book"] : []), ...(this.tasks ? ["Daily Tasks"] : [])];
    }
    key(key, processed = false) {
      if (!["B", "T", "Escape", "P", "F"].includes(key) || typeof processed !== "boolean") throw new Error("Invalid input");
      if (key === "P" && this.photo) { this.photo = false; this.events.push("Exit photo"); return; }
      if (key === "Escape" && this.photo) {
        this.photo = false;
        this.events.push("Exit photo");
        if (this.policy === "exclusive" || processed) return;
      } else if (processed) return;
      if (key === "P") { this.photo = true; this.events.push("Enter photo"); return; }
      if (this.policy === "exclusive" && this.photo) return;
      if (key === "B" || key === "T") {
        const field = key === "B" ? "book" : "tasks";
        const opening = !this[field];
        if (opening && this.policy === "exclusive") this.book = this.tasks = false;
        this[field] = opening;
        this.events.push((opening ? "Open " : "Close ") + (field === "book" ? "Fish Book" : "Daily Tasks"));
      } else if (key === "Escape") {
        if (this.book) this.events.push("Close Fish Book");
        if (this.tasks) this.events.push("Close Daily Tasks");
        this.book = this.tasks = false;
      } else if (key === "F" && !this.photo) {
        if (this.policy === "exclusive" && (this.book || this.tasks)) return;
        this.auto = !this.auto;
        this.events.push("Request Auto " + (this.auto ? "on" : "off"));
      }
    }
  }
  return { MenuOwnership };
});
