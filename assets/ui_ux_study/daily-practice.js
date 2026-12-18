(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.DailyPractice = api;
})(globalThis, function () {
  const periods = ["Daily", "Weekly"];
  const targets = { Daily: [3, 2, 4], Weekly: [10, 8, 12] };
  const titles = ["Catch fish", "Visit fishing spots", "Sell fish"];

  function create() {
    return {
      Daily: period("Daily", [3, 1, 4]),
      Weekly: period("Weekly", [10, 8, 12]),
    };
  }
  function period(name, progress) {
    return { generation: 0, tasks: targets[name].map((target, i) => ({
      id: String(i), title: titles[i], target, progress: progress[i], claimed: false,
    })), bonusClaimed: false };
  }
  function summary(state) {
    const completed = state.tasks.filter(t => t.progress >= t.target).length;
    const ready = state.tasks.filter(t => t.progress >= t.target && !t.claimed).length;
    const bonusReady = completed === state.tasks.length && !state.bonusClaimed;
    return { completed, ready: ready + Number(bonusReady), bonusReady };
  }
  // Simulated authoritative operation. A request from an earlier period is rejected.
  function claim(state, request) {
    if (!periods.includes(request.period)) throw new Error("Unknown period");
    const current = state[request.period];
    if (request.generation !== current.generation) return { state, count: 0, reason: "Period reset" };
    if (!["All", "Bonus", "0", "1", "2"].includes(request.target)) throw new Error("Unknown target");
    let count = 0;
    const tasks = current.tasks.map(t => {
      if ((request.target === "All" || request.target === t.id) && t.progress >= t.target && !t.claimed) {
        count++;
        return { ...t, claimed: true };
      }
      return t;
    });
    const bonus = (request.target === "All" || request.target === "Bonus") && summary(current).bonusReady;
    if (bonus) count++;
    const updated = { ...current, tasks, bonusClaimed: current.bonusClaimed || bonus };
    return { state: { ...state, [request.period]: updated }, count, reason: count ? null : "No rewards available" };
  }
  function reset(state, name) {
    if (!periods.includes(name)) throw new Error("Unknown period");
    return { ...state, [name]: { ...period(name, [0, 0, 0]), generation: state[name].generation + 1 } };
  }
  function complete(state, name) {
    if (!periods.includes(name)) throw new Error("Unknown period");
    return { ...state, [name]: { ...state[name], tasks: state[name].tasks.map(t => ({ ...t, progress: t.target })) } };
  }
  return { create, summary, claim, reset, complete };
});
