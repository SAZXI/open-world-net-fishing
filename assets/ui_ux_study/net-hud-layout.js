(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.NetHudLayout = api;
})(globalThis, function () {
  const devices = {
    desktop: { width: 1524, height: 764 },
    modern: { width: 625, height: 360, touch: [{ x: 29, y: 209, w: 74, h: 74 }, { x: 530, y: 212, w: 70, h: 70 }] },
    compact: { width: 666, height: 374, touch: [{ x: 29, y: 223, w: 74, h: 74 }, { x: 571, y: 226, w: 70, h: 70 }] }
  };
  const phases = ['idle', 'casting', 'soaking', 'challenge', 'hauling'];
  function overlap(a, b) {
    return Math.max(0, Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x)) *
      Math.max(0, Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y));
  }
  function layout(device, phase, proposal) {
    if (!Object.hasOwn(devices, device) || !phases.includes(phase) || !['current', 'larger', 'stable'].includes(proposal)) throw new RangeError('Invalid layout');
    const { width, height, touch = [] } = devices[device];
    const scale = Math.max(.55, Math.min(1, width / 1020, height / 600));
    const cancel = ['casting', 'soaking', 'challenge'].includes(phase);
    const ids = ['Net', 'Auto', 'Challenge', ...(cancel ? ['Cancel'] : [])];
    let buttons = [], bar = null, rows = 1;
    if (proposal === 'current') {
      const widths = { Net: 186, Auto: 80, Challenge: 108, Cancel: 78 };
      const total = (ids.reduce((sum, id) => sum + widths[id], 0) + 8 * (ids.length - 1)) * scale;
      let x = (width - total) / 2;
      const y = height - 58 - 58 * scale;
      buttons = ids.map(id => {
        const rect = { id, x, y, w: widths[id] * scale, h: 38 * scale };
        x += (widths[id] + 8) * scale;
        return rect;
      });
      if (phase === 'challenge') bar = { x: (width - 240 * scale) / 2, y: height - 58 - 82 * scale, w: 240 * scale, h: 18 * scale };
    } else {
      const widths = { Net: 160, Auto: 72, Challenge: 96, Cancel: 80 };
      const left = touch.length ? touch[0].x + touch[0].w + 12 : 12;
      const right = touch.length ? touch[1].x - 12 : width - 12;
      const rowWidth = list => list.reduce((sum, id) => sum + widths[id], 0) + 8 * (list.length - 1);
      // Stable layouts reserve the Cancel slot even while it is hidden.
      const slots = proposal === 'stable' ? ['Net', 'Auto', 'Challenge', 'Cancel'] : ids;
      const groups = rowWidth(slots) <= right - left ? [slots] : [slots.slice(0, 2), slots.slice(2)];
      rows = groups.length;
      const h = 48, bottom = height - 70;
      groups.forEach((group, row) => {
        let x = (left + right - rowWidth(group)) / 2;
        const y = bottom - (rows - row) * h - (rows - row - 1) * 8;
        for (const id of group) {
          if (ids.includes(id)) buttons.push({ id, x, y, w: widths[id], h });
          x += widths[id] + 8;
        }
      });
      if (phase === 'challenge') {
        const w = Math.min(300, right - left);
        bar = { x: (left + right - w) / 2, y: Math.min(...buttons.map(b => b.y)) - 28, w, h: 20 };
      }
    }
    return { width, height, touch, buttons, bar, rows, scale };
  }
  return { devices, phases, overlap, layout };
});
