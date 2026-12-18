// Model for practicing nested dialogs and gameplay input ownership.
(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.ModalStack = api;
})(globalThis, function () {
  class ModalStack {
    constructor() {
      this.stack = [];
      this.focus = null;
    }
    get top() {
      return this.stack.at(-1)?.id ?? null;
    }
    get gameplayAllowed() {
      return this.stack.length === 0;
    }
    open(id, controls) {
      if (!id || this.stack.some(entry => entry.id === id)) throw new Error("Dialog ID must be unique.");
      if (!controls.length || new Set(controls).size !== controls.length) throw new Error("Provide unique controls.");
      this.stack.push({ id, controls: [...controls], previousFocus: this.focus });
      this.focus = controls[0];
    }
    focusControl(control) {
      const entry = this.stack.at(-1);
      if (!entry?.controls.includes(control)) return false;
      this.focus = control;
      return true;
    }
    updateControls(id, controls) {
      const entry = this.stack.find(item => item.id === id);
      if (!entry) return false;
      if (!Array.isArray(controls) || !controls.length || new Set(controls).size !== controls.length) {
        throw new Error("Provide unique controls.");
      }
      entry.controls = [...controls];
      if (this.top === id && !entry.controls.includes(this.focus)) {
        this.focus = entry.controls[0];
      }
      return true;
    }
    close(id, availableOutside = []) {
      const entry = this.stack.at(-1);
      if (!entry || entry.id !== id) return false;
      this.stack.pop();
      const available = this.stack.at(-1)?.controls ?? availableOutside;
      this.focus = available.includes(entry.previousFocus) ? entry.previousFocus : (available[0] ?? null);
      return true;
    }
  }
  return { ModalStack };
});
