const grid = document.getElementById("focus-grid");
const compact = document.getElementById("compact");
const disable = document.getElementById("disable");
const upgrade = document.getElementById("upgrade");
const status = document.getElementById("focus-status");

grid.addEventListener("keydown", event => {
  if (!["ArrowRight", "ArrowLeft", "ArrowUp", "ArrowDown"].includes(event.key)) return;
  const buttons = [...grid.querySelectorAll("button")];
  if (!buttons.includes(event.target)) return;
  const boxes = buttons.map(button => {
    const rect = button.getBoundingClientRect();
    return {
      id: button.id, left: rect.left, right: rect.right, top: rect.top, bottom: rect.bottom,
      disabled: button.disabled, hidden: !button.getClientRects().length,
    };
  });
  const next = SpatialFocus.destination(boxes, event.target.id, event.key);
  event.preventDefault();
  if (next) document.getElementById(next).focus();
});
grid.addEventListener("click", event => {
  if (event.target.tagName === "BUTTON") status.textContent = `Activated: ${event.target.textContent}.`;
});
compact.addEventListener("change", () => grid.classList.toggle("compact", compact.checked));
disable.addEventListener("change", () => { upgrade.disabled = disable.checked; });
