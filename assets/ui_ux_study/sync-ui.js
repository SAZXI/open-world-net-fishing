const el = id => document.getElementById(id);
let study = SyncStudy.create();
let localDirty = false, remoteDirty = false;
const localForm = el("local-form"), remoteForm = el("remote-form");
function fill(form, data) {
  for (const key of SyncStudy.fields) {
    const field = form.elements[key];
    field.value = data[key];
    showError(field, "");
  }
}
function read(form) {
  return Object.fromEntries(SyncStudy.fields.map(key => [key, form.elements[key].value]));
}
function showError(field, message) {
  el(`${field.id}-error`).textContent = message;
  if (message) field.setAttribute("aria-invalid", "true");
  else field.removeAttribute("aria-invalid");
}
function validateForm(form) {
  const errors = SyncStudy.validate(read(form));
  for (const key of SyncStudy.fields) showError(form.elements[key], errors[key] || "");
  const first = SyncStudy.fields.find(key => errors[key]);
  if (!first) return true;
  el("status").textContent = "Correct the marked fields before saving.";
  form.elements[first].focus();
  return false;
}
function clearCorrectedErrors(form) {
  const errors = SyncStudy.validate(read(form));
  for (const key of SyncStudy.fields) {
    const field = form.elements[key];
    if (field.getAttribute("aria-invalid") === "true" && !errors[key]) showError(field, "");
  }
}
function render() {
  el("version").textContent = `Server version ${study.server.version}`;
  el("status").textContent = localDirty || remoteDirty ? "Save edited forms before synchronizing." : study.message;
  el("sync").disabled = localDirty || remoteDirty;
  el("resolve-form").hidden = !study.conflict;
  el("resolve-form").querySelector("button").disabled = localDirty || remoteDirty ||
    Boolean(study.conflict && study.conflict.version !== study.server.version);
  const list = el("conflicts");
  list.replaceChildren();
  if (!study.conflict) return;
  for (const key of study.conflict.fields) {
    const group = document.createElement("fieldset");
    const legend = document.createElement("legend");
    legend.textContent = key === "title" ? "Title" : "Notes";
    group.append(legend);
    for (const side of ["local", "remote"]) {
      const label = document.createElement("label");
      const radio = document.createElement("input");
      radio.type = "radio";
      radio.name = key;
      radio.value = side;
      radio.required = true;
      label.append(radio, document.createTextNode(`${side === "local" ? "This device" : "Other device"} · ${side === "local" ? study.draft[key] : study.conflict.remote[key]}`));
      group.append(label);
    }
    list.append(group);
  }
}
function refreshForms() {
  fill(localForm, study.draft);
  fill(remoteForm, study.server);
  localDirty = remoteDirty = false;
}
function markDirty() {
  el("sync").disabled = true;
  el("resolve-form").querySelector("button").disabled = true;
  if (el("status").textContent !== "Save edited forms before synchronizing.") {
    el("status").textContent = "Save edited forms before synchronizing.";
  }
}
localForm.addEventListener("input", () => { localDirty = true; clearCorrectedErrors(localForm); markDirty(); });
remoteForm.addEventListener("input", () => { remoteDirty = true; clearCorrectedErrors(remoteForm); markDirty(); });
localForm.addEventListener("submit", event => {
  event.preventDefault();
  if (!validateForm(localForm)) return;
  try { study = SyncStudy.saveLocal(study, read(localForm)); }
  catch (error) { el("status").textContent = error.message; return; }
  localDirty = false;
  render();
});
remoteForm.addEventListener("submit", event => {
  event.preventDefault();
  if (!validateForm(remoteForm)) return;
  try { study = SyncStudy.saveRemote(study, read(remoteForm)); }
  catch (error) { el("status").textContent = error.message; return; }
  remoteDirty = false;
  render();
});
el("sync").addEventListener("click", () => {
  study = SyncStudy.sync(study);
  refreshForms();
  render();
  if (study.conflict) el("resolve-title").focus();
});
el("resolve-form").addEventListener("submit", event => {
  event.preventDefault();
  const choices = Object.fromEntries(new FormData(event.currentTarget));
  study = SyncStudy.resolve(study, choices);
  refreshForms();
  render();
  el("sync").focus();
});
el("reset").addEventListener("click", () => {
  study = SyncStudy.create();
  refreshForms();
  render();
});
refreshForms();
render();
