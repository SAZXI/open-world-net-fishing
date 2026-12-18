(() => {
  const el = id => document.getElementById(id);
  const esc = text => String(text).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('"', '&quot;');
  function draw(proposal) {
    const device = el('device').value, phase = el('phase').value;
    const variant = proposal === 'current' ? 'current' : el('variant').value;
    const data = NetHudLayout.layout(device, phase, variant);
    const { width: w, height: h } = data;
    const showTouch = el('touch').checked;
    const rect = (r, fill, radius, extra = '') => `<rect x="${r.x}" y="${r.y}" width="${r.w}" height="${r.h}" rx="${radius}" fill="${fill}" ${extra}/>`;
    const label = (x, y, text, size, fill = '#edf5f8') => `<text x="${x}" y="${y}" font-size="${size}" fill="${fill}" text-anchor="middle" dominant-baseline="middle" font-family="system-ui, sans-serif">${esc(text)}</text>`;
    const name = proposal === 'current' ? 'Current estimate' : 'Larger targets';
    let svg = `<svg viewBox="0 0 ${w} ${h}" role="img" aria-label="${name} for ${device}, ${phase}"><defs><linearGradient id="sky-${proposal}" x2="0" y2="1"><stop stop-color="#70b7d8"/><stop offset="1" stop-color="#b1d4e3"/></linearGradient></defs>
      <rect width="${w}" height="${h}" fill="#70a86e"/>
      <rect width="${w}" height="${h * .43}" fill="url(#sky-${proposal})"/>
      <rect y="${h * .43}" width="${w}" height="${h * .26}" fill="#2699bc"/>
      <path d="M0 ${h * .75} Q ${w * .4} ${h * .62} ${w} ${h * .72} V ${h} H 0 Z" fill="#75a66c"/>`;
    if (showTouch) for (const [i, t] of data.touch.entries()) {
      svg += `<ellipse cx="${t.x + t.w / 2}" cy="${t.y + t.h / 2}" rx="${t.w / 2}" ry="${t.h / 2}" fill="#183343" fill-opacity=".5" stroke="#c9e3ec" stroke-width="2"/>`;
      svg += label(t.x + t.w / 2, t.y + t.h / 2, i === 0 ? 'Move' : 'Jump', 12);
    }
    const collisions = [];
    for (const b of data.buttons) {
      const hit = data.touch.some(t => NetHudLayout.overlap(b, t) > 0);
      if (hit) collisions.push(b.id);
      svg += rect(b, '#183343', Math.min(18, b.h / 2), hit && showTouch ? 'stroke="#ff7979" stroke-width="3"' : '');
      const text = b.id === 'Net' ? 'Twine Net · 0/5' : b.id === 'Challenge' && phase === 'challenge' ? 'Tap!' : b.id;
      svg += label(b.x + b.w / 2, b.y + b.h / 2, text, proposal === 'current' ? 13 * data.scale : 15);
    }
    if (data.bar) {
      const b = data.bar;
      svg += rect(b, '#203746', 5);
      svg += rect({ x: b.x + b.w * .44, y: b.y + 2, w: b.w * .38, h: b.h - 4 }, '#3b9d81', 3);
      svg += rect({ x: b.x + b.w * .55, y: b.y + 1, w: b.w * .16, h: b.h - 2 }, '#ffd65c', 3);
      svg += rect({ x: b.x + b.w * .5, y: b.y - 2, w: 3, h: b.h + 4 }, '#fff', 1);
    }
    el(proposal).innerHTML = svg + '</svg>';
    const small = data.buttons.filter(b => b.w < 44 || b.h < 44).map(b => b.id);
    const dimensions = data.buttons.map(b => `${b.id} ${b.w.toFixed(1)} × ${b.h.toFixed(1)}`).join(' · ');
    el(proposal + '-summary').textContent = `${w} × ${h} · ${data.rows} row(s). ${dimensions}. Below 44 units: ${small.join(', ') || 'none'}. Sampled touch intersections: ${collisions.join(', ') || 'none'}.`;
  }
  function render() {
    draw('current'); draw('larger');
    const variant = el('variant').value;
    el('proposal-title').textContent = variant === 'stable' ? 'Stable positions proposal' : 'Larger targets proposal';
    const before = NetHudLayout.layout(el('device').value, 'idle', variant).buttons;
    const after = NetHudLayout.layout(el('device').value, 'soaking', variant).buttons;
    const moves = before.map(b => {
      const next = after.find(n => n.id === b.id);
      return { id: b.id, distance: Math.hypot(next.x - b.x, next.y - b.y) };
    });
    el('movement').textContent = 'Idle to soaking movement · ' + moves.map(m => `${m.id} ${m.distance.toFixed(1)} units`).join(' · ');
  }
  for (const id of ['device', 'phase', 'touch', 'variant']) el(id).addEventListener('change', render);
  render();
})();
