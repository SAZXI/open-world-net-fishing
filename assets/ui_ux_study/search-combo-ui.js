(function () {
  const fish = [
    { id: 'minnow', name: 'Silver Minnow' }, { id: 'perch', name: 'Harbor Perch' },
    { id: 'ray', name: 'Lantern Ray' }, { id: 'snapper', name: 'Reef Snapper' },
  ];
  const input = document.getElementById('fish-query');
  const list = document.getElementById('fish-options');
  const status = document.getElementById('search-status');
  const result = document.getElementById('search-result');
  let state = SearchCombo.create();
  let composing = false;
  let renderedItems = null;
  const matches = query => fish.filter(item => item.name.toLowerCase().includes(query.trim().toLowerCase()));
  function render() {
    const open = state.phase === 'ready';
    input.setAttribute('aria-expanded', String(open));
    input.removeAttribute('aria-activedescendant');
    list.hidden = !open;
    if (renderedItems !== state.items) {
      list.replaceChildren();
      state.items.forEach(item => {
        const option = document.createElement('li');
        option.id = `option-${item.id}`;
        option.setAttribute('role', 'option');
        option.textContent = item.name;
        list.append(option);
      });
      renderedItems = state.items;
    }
    [...list.children].forEach((option, index) => {
      const selected = open && index === state.active;
      option.setAttribute('aria-selected', String(selected));
      if (selected) {
        input.setAttribute('aria-activedescendant', option.id);
        option.scrollIntoView({ block: 'nearest' });
      }
    });
    const message = state.phase === 'loading' ? 'Loading suggestions…' : state.phase === 'empty'
      ? 'No suggestions. You can still search your text.' : state.phase === 'error'
        ? 'Suggestions unavailable. You can still search or edit the text to retry.' : '';
    if (status.textContent !== message) status.textContent = message;
  }
  function act(action) {
    const next = SearchCombo.transition(state, action);
    if (next !== state) { state = next; render(); }
  }
  function request(action) {
    act(action);
    if (state.phase !== 'loading') return;
    const { token, query } = state;
    // Deliberately vary latency to demonstrate responses arriving out of order.
    setTimeout(() => {
      act(query.trim().toLowerCase() === 'offline' ? { type: 'error', token }
        : { type: 'result', token, items: matches(query) });
    }, query.length < 3 ? 700 : 180);
  }
  function choose(id) {
    act({ type: 'choose', id });
    input.value = state.query;
    input.focus();
    result.textContent = '';
  }
  input.addEventListener('compositionstart', () => { composing = true; act({ type: 'dismiss' }); });
  input.addEventListener('compositionend', () => { composing = false; request({ type: 'query', value: input.value }); });
  input.addEventListener('input', () => {
    result.textContent = '';
    if (!composing) request({ type: 'query', value: input.value });
  });
  input.addEventListener('keydown', event => {
    if (composing || event.isComposing || event.ctrlKey || event.metaKey || event.altKey || event.shiftKey) return;
    if (event.key === 'Escape' && state.phase !== 'closed') {
      event.preventDefault(); act({ type: 'dismiss' });
    } else if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      if (state.phase === 'ready') {
        event.preventDefault(); act({ type: 'move', direction: event.key === 'ArrowDown' ? 1 : -1 });
      } else if (state.phase !== 'loading' && input.value.trim()) {
        event.preventDefault(); request({ type: 'query', value: input.value });
      }
    } else if (event.key === 'Enter' && state.active >= 0) {
      event.preventDefault(); choose(state.items[state.active].id);
    }
  });
  input.addEventListener('blur', () => act({ type: 'dismiss' }));
  list.addEventListener('pointerdown', event => event.preventDefault());
  list.addEventListener('click', event => {
    const option = event.target.closest('[role="option"]');
    if (option && list.contains(option)) choose(option.id.slice('option-'.length));
  });
  document.getElementById('search-form').addEventListener('submit', event => {
    event.preventDefault();
    const query = input.value.trim();
    act({ type: 'dismiss' });
    result.textContent = query ? `Search results for “${query}” · ${matches(query).map(item => item.name).join(', ') || 'No matches'}` : 'Enter a fish name to search.';
  });
  render();
})();
