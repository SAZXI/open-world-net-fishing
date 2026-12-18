(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.AimFeedback = api;
})(globalThis, function () {
  "use strict";
  // Models the position and radius interpolation in NetAimPreview.
  const RATE = 22;
  class AimFeedback {
    constructor() { this.hide(); }
    hide() {
      this.position = null;
      this.radius = null;
      this.target = null;
      this.state = "hidden";
    }
    update(target, radius, state, dt) {
      if (!Array.isArray(target) || target.length !== 2 || !target.every(Number.isFinite) ||
          !Number.isFinite(radius) || radius <= 0 || !Number.isFinite(dt) || dt < 0 ||
          !["water", "snapped", "trophy", "invalid"].includes(state)) throw new Error("Invalid aim sample");
      this.target = [...target];
      this.state = state;
      if (!this.position) {
        this.position = [...target];
        this.radius = radius;
      } else {
        const alpha = 1 - Math.exp(-RATE * dt);
        this.position = this.position.map((v, i) => v + (target[i] - v) * alpha);
        this.radius += (radius - this.radius) * alpha;
      }
      return Math.hypot(...this.position.map((v, i) => v - target[i]));
    }
  }
  return { AimFeedback, RATE };
});
