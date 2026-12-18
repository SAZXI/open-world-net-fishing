(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.WorldStatusStudy = api;
})(globalThis, function () {
  "use strict";
  const events = Object.freeze({
    glowtide: { name:"Glowtide Surge", short:"Glowtide", warning:20, active:180, summary:"+35% Luck · +45% Mut · Star/Rainbow Surge" },
    storm: { name:"Storm Surge", short:"Storm Surge", warning:15, active:150, summary:"+22% Luck · Storm 3.8x · +20% Challenge Window" },
    deep: { name:"Deep Frenzy", short:"Deep Frenzy", warning:15, active:150, summary:"Outer +40% Luck · Outer Hotspots · Coral/Moss" },
  });
  const controls = Object.freeze({ current:[134.28,22.38], lines:[188,44], compact:[88,44] });
  function initial() { return { layout:"lines", phase:"idle", event:"glowtide", remaining:0, toast:0, open:false }; }
  function update(s, action) {
    switch (action.type) {
      case "layout":
        if (!Object.hasOwn(controls, action.value)) throw new RangeError("Unknown layout");
        return { ...s, layout:action.value };
      case "phase": {
        if (!["idle","warning","active"].includes(action.value) || !Object.hasOwn(events,action.event)) throw new RangeError("Unknown phase or event");
        const e=events[action.event];
        return { ...s, phase:action.value, event:action.event, remaining:action.value === "idle" ? 0 : e[action.value], toast:action.value === "idle" ? 0 : 5 };
      }
      case "toggle": return { ...s, open:!s.open };
      case "close": return { ...s, open:false };
      case "tick": {
        if (!Number.isFinite(action.seconds) || action.seconds < 0) throw new RangeError("Invalid elapsed time");
        let elapsed=action.seconds, phase=s.phase, remaining=s.remaining, toast=s.toast;
        if (phase === "warning" && elapsed >= remaining) {
          elapsed -= remaining; phase="active"; remaining=events[s.event].active; toast=5;
        }
        remaining=Math.max(0,remaining-elapsed); toast=Math.max(0,toast-elapsed);
        if (remaining === 0) { phase="idle"; toast=0; }
        return { ...s, remaining, toast, phase };
      }
      default: throw new RangeError("Unknown action");
    }
  }
  function overlaps(a,b) { return a.x < b.x+b.w && a.x+a.w > b.x && a.y < b.y+b.h && a.y+a.h > b.y; }
  function geometry(layout, width, enlarged = false) {
    if (!Object.hasOwn(controls,layout) || !Number.isFinite(width) || width < 460) throw new RangeError("Invalid scene");
    const [w,h]=enlarged && layout !== "current"
      ? [layout === "lines" ? 220 : 112,60] : controls[layout];
    const pill={x:144,y:10,w,h};
    const panel={x:144,y:10+h+6,w:272,h:166};
    const toast={x:(width-360)/2,y:62,w:360,h:34};
    return {pill,panel,toast,overlap:overlaps(panel,toast)};
  }
  function display(s) {
    const e=events[s.event], seconds=Math.ceil(s.remaining), time=Math.floor(seconds/60)+":"+String(seconds%60).padStart(2,"0");
    const headline=s.phase === "idle" ? "Day · Clear" : e.short+" · "+time;
    const detail=s.phase === "idle" ? "High tide" : s.phase === "warning" ? "Approaching" : "Event active";
    return { headline,detail, name:e.name, summary:e.summary, time,
      notice:s.phase === "warning" ? e.name+" approaching in "+time : e.name+" active! "+e.summary };
  }
  return { events, controls, initial, update, geometry, overlaps, display };
});
