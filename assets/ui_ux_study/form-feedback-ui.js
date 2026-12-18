(() => {
  const el = id => document.getElementById(id);
  const fields = { name: el("waypoint-name"), distance: el("waypoint-distance") };
  const summary = el("waypoint-errors"), list = el("waypoint-error-list"), status = el("waypoint-status");
  let attempted = false;
  function render(errors) {
    list.replaceChildren();
    for (const [key, field] of Object.entries(fields)) {
      const message = errors[key] || "";
      field.setAttribute("aria-invalid", String(Boolean(message)));
      const inline = el(`waypoint-${key}-error`);
      inline.textContent = message;
      inline.hidden = !message;
      if (message) {
        const item = document.createElement("li"), link = document.createElement("a");
        link.href = `#${field.id}`;
        link.textContent = message;
        link.addEventListener("click", event => { event.preventDefault(); field.focus(); });
        item.append(link);
        list.append(item);
      }
    }
    summary.hidden = Object.keys(errors).length === 0;
  }
  const values = () => ({ name: fields.name.value, distance: fields.distance.value });
  for (const field of Object.values(fields)) field.addEventListener("input", () => {
    status.textContent = "";
    if (attempted) render(FormFeedback.validate(values()));
  });
  el("waypoint-form").addEventListener("submit", event => {
    event.preventDefault();
    attempted = true;
    const errors = FormFeedback.validate(values());
    render(errors);
    if (Object.keys(errors).length) { status.textContent = ""; summary.focus(); return; }
    status.textContent = "Waypoint saved in this practice session.";
    attempted = false;
  });
})();
