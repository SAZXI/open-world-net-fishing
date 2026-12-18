(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.LoadingStudy = api;
})(globalThis, function () {
  function initial() {
    return { now: 0, nextId: 1, selected: "Coast", active: null, events: [],
      cache: { Coast: { updated: 0, value: "12 catches" } }, status: "ready", log: [] };
  }
  function start(s, { collection, delay, fail = false }) {
    if (!["Coast", "Reef"].includes(collection) || !Number.isSafeInteger(delay) || delay < 0)
      throw new RangeError("Invalid request");
    const id = s.nextId;
    const events = [...s.events,
      { at: s.now + delay, kind: fail ? "failure" : "result", id, collection },
      { at: s.now + 300, kind: "indicator", id, collection }];
    return { ...s, nextId: id + 1, selected: collection, active: id, events,
      status: s.cache[collection] ? "refreshing" : "waiting",
      log: [...s.log, `t=${s.now} Request ${id} started for ${collection}`] };
  }
  function advance(s, ms) {
    if (!Number.isSafeInteger(ms) || ms < 0) throw new RangeError("Invalid time step");
    const end = s.now + ms;
    const due = s.events.filter(e => e.at <= end).sort((a, b) =>
      a.at - b.at || Number(a.kind === "indicator") - Number(b.kind === "indicator"));
    let next = { ...s, now: end, events: s.events.filter(e => e.at > end), cache: { ...s.cache }, log: [...s.log] };
    for (const event of due) {
      if (event.id !== next.active) {
        if (event.kind !== "indicator") next.log.push(`t=${event.at} Ignored late request ${event.id}`);
        continue;
      }
      if (event.kind === "indicator") {
        next.status = next.cache[next.selected] ? "refreshing-indicator" : "loading";
        next.log.push(`t=${event.at} Loading indicator shown`);
      } else if (event.kind === "result") {
        next.cache[event.collection] = { updated: event.at, value: event.collection === "Coast" ? "12 catches" : "8 catches" };
        next.active = null;
        next.status = "ready";
        next.log.push(`t=${event.at} ${event.collection} loaded`);
      } else {
        next.active = null;
        next.status = next.cache[next.selected] ? "stale-error" : "error";
        next.log.push(`t=${event.at} Read failed for ${event.collection}`);
      }
    }
    return next;
  }
  return { initial, start, advance };
});
