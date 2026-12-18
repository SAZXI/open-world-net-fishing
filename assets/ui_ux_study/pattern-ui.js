const tabs = [...document.querySelectorAll('[role="tab"]')];
function activateTab(index) {
  tabs.forEach((tab, i) => {
    const active = i === index;
    tab.setAttribute("aria-selected", String(active));
    tab.tabIndex = active ? 0 : -1;
    document.getElementById(tab.getAttribute("aria-controls")).hidden = !active;
  });
}
tabs.forEach((tab, index) => {
  tab.addEventListener("focus", () => activateTab(index));
  tab.addEventListener("click", () => activateTab(index));
  tab.addEventListener("keydown", event => {
    const next = PatternModel.tabDestination(index, event.key, tabs.length);
    if (next === null) return;
    event.preventDefault();
    tabs[next].focus();
  });
});
const dialog = document.getElementById("sale-dialog");
const review = document.getElementById("review");
const patternStatus = document.getElementById("pattern-status");
review.addEventListener("click", () => {
  dialog.returnValue = "";
  dialog.showModal();
});
dialog.addEventListener("close", () => {
  patternStatus.textContent = dialog.returnValue === "confirm"
    ? "Practice sale confirmed."
    : "Practice sale canceled.";
  review.focus();
});

const detailsDialog = document.getElementById("details-dialog");
const detailsReview = document.getElementById("review-details");
detailsReview.addEventListener("click", () => {
  detailsDialog.returnValue = "";
  detailsDialog.showModal();
  document.getElementById("details-title").focus();
});
detailsDialog.addEventListener("close", () => {
  patternStatus.textContent = detailsDialog.returnValue === "confirm"
    ? "Practice sale confirmed."
    : "Practice sale canceled.";
  detailsReview.focus();
});
