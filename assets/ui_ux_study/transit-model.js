(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.TransitModel = api;
})(globalThis, function () {
  // Fictional same-day local minutes. Live updates are valid only in the live scenario.
  const routes = [
    { id: "express", name: "Rail and tram", transfer: 5, transferStepFree: true, legs: [
      { name: "Rail R", depart: 545, arrive: 558, delay: 6, stepFree: true },
      { name: "Tram T", depart: 565, arrive: 575, delay: 0, stepFree: true },
    ] },
    { id: "bus", name: "Bus B", transfer: 0, transferStepFree: true, legs: [
      { name: "Bus B", depart: 547, arrive: 579, delay: 0, stepFree: null },
    ] },
    { id: "direct", name: "Direct rail", transfer: 0, transferStepFree: true, legs: [
      { name: "Rail D", depart: 552, arrive: 583, delay: 2, stepFree: true },
    ] },
    { id: "stairs", name: "Station shuttle", transfer: 0, transferStepFree: true, legs: [
      { name: "Shuttle S", depart: 550, arrive: 570, delay: 0, stepFree: false, cancelled: true },
    ] },
  ];
  function evaluate({ earliest = 540, stepFree = false, feed = "live", sort = "arrival" } = {}) {
    if (!Number.isInteger(earliest) || earliest < 0 || earliest >= 1440 || typeof stepFree !== "boolean" ||
        !["live", "stale", "offline"].includes(feed) || !["arrival", "transfers"].includes(sort)) throw new RangeError("Invalid search");
    const live = feed === "live", excluded = [], results = [];
    for (const route of routes) {
      const legs = route.legs.map(leg => ({ ...leg, depart: leg.depart + (live ? leg.delay : 0), arrive: leg.arrive + (live ? leg.delay : 0) }));
      const access = route.transferStepFree === false || legs.some(l => l.stepFree === false) ? "no"
        : route.transferStepFree == null || legs.some(l => l.stepFree == null) ? "unknown" : "yes";
      let reason = "", reasonDetail = "";
      if (live && legs.some(l => l.cancelled)) reason = "Service cancelled";
      else if (legs[0].depart < earliest) reason = "Departs before the requested time";
      else if (legs.some((leg, i) => i > 0 && leg.depart < legs[i - 1].arrive + route.transfer)) {
        reason = "Transfer time is too short";
        const index = legs.findIndex((leg, i) => i > 0 && leg.depart < legs[i - 1].arrive + route.transfer);
        reasonDetail = `${legs[index].depart - legs[index - 1].arrive} min available, ${route.transfer} min required`;
      }
      else if (stepFree && access !== "yes") reason = access === "unknown" ? "Step-free access unconfirmed" : "Not step-free";
      const item = { id: route.id, name: route.name, legs, access, transferMinutes: route.transfer, transfers: legs.length - 1,
        depart: legs[0].depart, arrive: legs.at(-1).arrive, timing: live ? "live estimate" : "schedule only" };
      if (reason) excluded.push({ ...item, reason, reasonDetail });
      else results.push(item);
    }
    results.sort((a, b) => sort === "transfers" ? a.transfers - b.transfers || a.arrive - b.arrive : a.arrive - b.arrive || a.transfers - b.transfers);
    return { results, excluded, feed };
  }
  function time(minutes) { return `${String(Math.floor(minutes / 60)).padStart(2, "0")}:${String(minutes % 60).padStart(2, "0")}`; }
  return { evaluate, time };
});
