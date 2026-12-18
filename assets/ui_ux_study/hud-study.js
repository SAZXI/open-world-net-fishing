const phase = document.getElementById("phase");
const states = {
  ready: { state: "Ready to cast", action: "Cast net", capacity: "Bag 4/20" },
  casting: { state: "Net in water", action: "Casting…", capacity: "Bag 4/20" },
  caught: { state: "Catch received", action: "Cast net", capacity: "Bag 5/20" },
};
function renderHud() {
  const data = states[phase.value];
  for (const key of ["state", "action", "capacity"]) {
    document.querySelectorAll(`.hud .${key}`).forEach(tile => { tile.textContent = data[key]; });
  }
  document.getElementById("announcement").textContent = `All previews show ${data.state}.`;
}
phase.addEventListener("change", renderHud);
renderHud();
