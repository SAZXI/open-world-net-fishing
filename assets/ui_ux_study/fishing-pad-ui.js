(() => {
  const el = id => document.getElementById(id);
  const pad = new FishingPad.FishingPad();
  const names = Object.fromEntries(FishingPad.fish.map(f => [f.id, f.name]));
  const labels = { filter: "Rare fish filter", close: "Close book", back: "Back to book", ...names };
  let source = "virtual";
  let down = new Set();
  let lastRender = "";
  function render() {
    const state = JSON.stringify([pad.connected, pad.phase, pad.screen, pad.focus, pad.rareOnly, pad.detail, pad.events.length]);
    if (state === lastRender) return;
    lastRender = state;
    const screen = el("pad-screen");
    screen.replaceChildren();
    const title = document.createElement("h2");
    title.textContent = pad.screen === "play" ? "Fishing · " + pad.phase : pad.screen === "book" ? "Fish book" : names[pad.detail];
    screen.append(title);
    const hint = document.createElement("p");
    hint.textContent = pad.screen === "play" ? "A · Fishing action / B · Cancel / Y · Fish book" :
      pad.screen === "book" ? "Up and Down · Select / A · Activate / B · Close" : "A or B · Return";
    screen.append(hint);
    const list = document.createElement("ul");
    list.className = "pad-list";
    for (const id of pad.controls()) {
      const item = document.createElement("li");
      item.className = id === pad.focus ? "selected" : "";
      item.textContent = (id === pad.focus ? "▶ " : "") + labels[id] + (id === "filter" ? (pad.rareOnly ? " · On" : " · Off") : "");
      list.append(item);
    }
    if (list.children.length) screen.append(list);
    el("phase").value = pad.phase;
    el("rare").checked = pad.rareOnly;
    el("connection").textContent = pad.connected ? "Input connected" : "Waiting for a standard gamepad";
    el("pad-log").replaceChildren(...pad.events.slice(-12).reverse().map(event => {
      const item = document.createElement("li");
      item.textContent = event;
      return item;
    }));
  }
  function sample() {
    pad.sample([...down]);
    render();
  }
  function pulse(button) {
    if (source !== "virtual") return;
    pad.sample([]);
    pad.sample([button]);
    pad.sample([]);
    render();
  }
  function changeSource() {
    source = el("source").value;
    down.clear();
    pad.disconnect();
    if (source === "virtual") pad.connect();
    for (const button of el("pad-actions").querySelectorAll("button")) button.disabled = source !== "virtual";
    render();
  }
  el("source").addEventListener("change", changeSource);
  el("pad-actions").addEventListener("click", event => {
    const button = event.target.closest("[data-button]");
    if (button) pulse(button.dataset.button);
  });
  const keys = { Enter: "A", Escape: "B", y: "Y", Y: "Y", ArrowUp: "Up", ArrowDown: "Down" };
  window.addEventListener("keydown", event => {
    if (source !== "virtual" || /^(INPUT|SELECT|A)$/.test(event.target.tagName) ||
        (event.target.tagName === "BUTTON" && !event.target.closest("#pad-actions"))) return;
    const button = keys[event.key];
    if (!button) return;
    event.preventDefault();
    if (!event.repeat) { down.add(button); sample(); }
  });
  window.addEventListener("keyup", event => {
    const button = keys[event.key];
    if (source === "virtual" && button) { down.delete(button); sample(); }
  });
  window.addEventListener("blur", () => { down.clear(); if (source === "virtual") sample(); });
  el("phase").addEventListener("change", event => { pad.setPhase(event.target.value); render(); });
  el("rare").addEventListener("change", event => { pad.setRareOnly(event.target.checked); render(); });
  function poll() {
    if (source === "gamepad") {
      const device = Array.from(navigator.getGamepads?.() ?? []).find(g => g && g.mapping === "standard");
      if (!device && pad.connected) pad.disconnect();
      if (device) {
        const mapping = { A: 0, B: 1, Y: 3, Up: 12, Down: 13 };
        const pressed = Object.keys(mapping).filter(key => device.buttons[mapping[key]]?.pressed);
        if (!pad.connected) pad.connect(pressed);
        else pad.sample(pressed);
      }
      render();
    }
    requestAnimationFrame(poll);
  }
  pad.connect();
  render();
  requestAnimationFrame(poll);
})();
