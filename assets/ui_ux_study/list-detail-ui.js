(function () {
  const el = id => document.getElementById(id);
  const media = window.matchMedia('(min-width: 720px)');
  let state = ListDetail.create(media.matches);
  const buttons = new Map();
  function readSelection() {
    const id = new URLSearchParams(window.location.hash.slice(1)).get('species');
    return ListDetail.items.some(item => item.id === id) ? id : null;
  }
  function syncLocation() {
    const id = readSelection();
    state = ListDetail.transition(state, id ? { type: 'select', id } : { type: 'back' });
  }
  syncLocation();
  for (const item of ListDetail.items) {
    const row = document.createElement('li');
    const button = document.createElement('button');
    const mark = document.createElement('span');
    button.type = 'button';
    button.append(document.createTextNode(item.name));
    mark.className = 'selected-mark';
    mark.textContent = ' · Selected';
    button.append(mark);
    button.addEventListener('click', () => {
      if (state.selected !== item.id) {
        if (state.selected) window.history.replaceState(window.history.state, '', `#species=${item.id}`);
        else window.history.pushState({ collectionEntry: true }, '', `#species=${item.id}`);
      }
      state = ListDetail.transition(state, { type: 'select', id: item.id });
      render();
      if (!state.wide) el('detail-title').focus();
    });
    row.append(button);
    el('species-list').append(row);
    buttons.set(item.id, { button, mark });
  }
  function render() {
    const view = ListDetail.view(state);
    el('panes').dataset.wide = String(state.wide);
    el('list-pane').hidden = !view.listVisible;
    el('detail-pane').hidden = !view.detailVisible;
    el('back-list').hidden = !view.backVisible;
    el('detail-title').textContent = view.item ? view.item.name : 'Species details';
    el('detail-zone').textContent = view.item ? `Zone · ${view.item.zone}` : '';
    el('detail-note').textContent = view.item ? view.item.note : 'Choose a species from the list.';
    el('detail-value').textContent = view.item ? `Value · ${view.item.value} coins` : '';
    for (const [id, { button, mark }] of buttons) {
      const selected = id === state.selected;
      mark.hidden = !selected;
      if (selected) button.setAttribute('aria-current', 'true');
      else button.removeAttribute('aria-current');
    }
  }
  el('back-list').addEventListener('click', () => {
    if (window.history.state?.collectionEntry) window.history.back();
    else {
      window.history.replaceState(null, '', window.location.pathname + window.location.search);
      syncLocation();
      render();
      buttons.get(state.returnId)?.button.focus();
    }
  });
  window.addEventListener('popstate', () => {
    const previous = state.selected;
    syncLocation();
    render();
    if (!state.wide && previous !== state.selected) {
      if (state.selected) el('detail-title').focus();
      else buttons.get(state.returnId)?.button.focus();
    }
  });
  media.addEventListener('change', event => {
    const active = document.activeElement;
    const listFocused = el('list-pane').contains(active);
    const detailFocused = el('detail-pane').contains(active);
    state = ListDetail.transition(state, { type: 'resize', wide: event.matches });
    render();
    const view = ListDetail.view(state);
    if (listFocused && !view.listVisible) el('detail-title').focus();
    else if (detailFocused && !view.detailVisible) buttons.get(state.returnId)?.button.focus();
    else if (active === el('back-list') && !view.backVisible) el('detail-title').focus();
  });
  render();
})();
