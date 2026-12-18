const form = document.getElementById("label-form");
const field = document.getElementById("label");
const error = document.getElementById("label-error");
const save = document.getElementById("save-label");
const status = document.getElementById("save-status");
let pending = false;
let savedLabel = "";
function validLabel(value) {
  const length = FormFeedback.characterCount(value);
  return length >= 2 && length <= 24;
}
function showError(invalid) {
  field.setAttribute("aria-invalid", String(invalid));
  error.textContent = invalid ? "Enter a fish label with 2 to 24 characters." : "";
  error.hidden = !invalid;
}
field.addEventListener("input", () => {
  if (validLabel(field.value)) showError(false);
  status.textContent = "";
});
form.addEventListener("submit", event => {
  event.preventDefault();
  if (pending) return;
  if (!validLabel(field.value)) {
    showError(true);
    // Submitting with Enter can leave focus in the field, so provide live feedback too.
    status.textContent = document.activeElement === field ? "Fish label needs 2 to 24 characters." : "";
    field.focus();
    return;
  }
  showError(false);
  pending = true;
  const submitted = field.value.trim();
  field.readOnly = true;
  save.setAttribute("aria-disabled", "true");
  status.textContent = "Saving label…";
  setTimeout(() => {
    pending = false;
    savedLabel = submitted;
    field.readOnly = false;
    save.setAttribute("aria-disabled", "false");
    status.textContent = `Label “${savedLabel}” saved in this practice session.`;
  }, 500);
});
for (const id of ["primary", "secondary"]) {
  document.getElementById(id).addEventListener("click", () => {
    document.getElementById("sample-status").textContent = `${id === "primary" ? "Primary" : "Secondary"} sample activated.`;
  });
}
