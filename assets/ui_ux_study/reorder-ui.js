(function () {
  const names = { minnow: 'Silver Minnow', perch: 'Harbor Perch', ray: 'Lantern Ray', snapper: 'Reef Snapper' };
  const list = document.getElementById('favorites');
  const status = document.getElementById('move-status');
  const rows = new Map();
  let order = Reorder.initial();
  let dragging = null;
  function render() {
    order.forEach((id, index) => {
      const row = rows.get(id);
      row.up.disabled = index === 0;
      row.down.disabled = index === order.length - 1;
      list.append(row.element);
    });
  }
  function move(id, index, direction) {
    const next = Reorder.move(order, id, index);
    if (next === order) return;
    order = next;
    render();
    status.textContent = `${names[id]} moved to position ${index + 1} of ${order.length}.`;
    if (direction) {
      const row = rows.get(id);
      const preferred = direction < 0 ? row.up : row.down;
      (preferred.disabled ? direction < 0 ? row.down : row.up : preferred).focus();
    }
  }
  for (const id of order) {
    const element = document.createElement('li');
    const name = document.createElement('span');
    name.className = 'favorite-name'; name.textContent = names[id];
    const handle = document.createElement('span');
    handle.className = 'drag-handle'; handle.textContent = 'Drag'; handle.draggable = true;
    handle.setAttribute('aria-hidden', 'true');
    handle.addEventListener('dragstart', event => {
      dragging = id; event.dataTransfer.setData('text/plain', id); event.dataTransfer.effectAllowed = 'move';
    });
    handle.addEventListener('dragend', () => { dragging = null; });
    element.addEventListener('dragover', event => { if (dragging) { event.preventDefault(); event.dataTransfer.dropEffect = 'move'; } });
    element.addEventListener('drop', event => {
      if (!dragging) return;
      event.preventDefault();
      const source = dragging; dragging = null;
      move(source, order.indexOf(id));
    });
    const actions = document.createElement('div'); actions.className = 'move-actions';
    const up = document.createElement('button'), down = document.createElement('button');
    for (const [button, direction, label] of [[up, -1, 'Move up'], [down, 1, 'Move down']]) {
      button.type = 'button'; button.textContent = label;
      button.setAttribute('aria-label', `${label}: ${names[id]}`);
      button.addEventListener('click', () => move(id, order.indexOf(id) + direction, direction));
      actions.append(button);
    }
    element.append(name, handle, actions);
    rows.set(id, { element, up, down });
  }
  document.getElementById('reset-order').addEventListener('click', () => {
    order = Reorder.initial(); render(); status.textContent = 'Original order restored.';
  });
  render();
})();
