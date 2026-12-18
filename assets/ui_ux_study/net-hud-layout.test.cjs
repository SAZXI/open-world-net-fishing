const test = require('node:test');
const assert = require('node:assert/strict');
const { devices, phases, layout, overlap } = require('./net-hud-layout.js');

test('current estimate reproduces the measured idle button dimensions', () => {
  const measured = { desktop: [186, 38, 80], modern: [111.6, 22.8, 48], compact: [115.94, 23.69, 49.87] };
  for (const [device, [netWidth, height, autoWidth]] of Object.entries(measured)) {
    const { buttons } = layout(device, 'idle', 'current');
    assert.ok(Math.abs(buttons[0].w - netWidth) < .02);
    assert.ok(Math.abs(buttons[0].h - height) < .02);
    assert.ok(Math.abs(buttons[1].w - autoWidth) < .02);
  }
});
test('larger targets stay within the viewport and clear sampled touch controls in every phase', () => {
  for (const device of Object.keys(devices)) for (const phase of phases) {
    const { buttons, bar, touch, width, height } = layout(device, phase, 'larger');
    for (const b of buttons) {
      assert.ok(b.w >= 44 && b.h >= 44);
      assert.ok(b.x >= 0 && b.y >= 0 && b.x + b.w <= width && b.y + b.h <= height);
      for (const t of touch) assert.equal(overlap(b, t), 0);
      for (const other of buttons) if (other !== b) assert.equal(overlap(b, other), 0);
      if (bar) assert.equal(overlap(b, bar), 0);
    }
  }
});
test('the modern proposal wraps for Cancel while compact remains on one row', () => {
  assert.equal(layout('modern', 'idle', 'larger').rows, 1);
  assert.equal(layout('modern', 'challenge', 'larger').rows, 2);
  assert.equal(layout('compact', 'challenge', 'larger').rows, 1);
  assert.equal(layout('modern', 'hauling', 'larger').buttons.some(b => b.id === 'Cancel'), false);
  assert.throws(() => layout('unknown', 'idle', 'current'), RangeError);
});
test('stable positions reserve the cancel slot without moving existing controls', () => {
  for (const device of Object.keys(devices)) {
    const idle = layout(device, 'idle', 'stable');
    for (const phase of phases) {
      const active = layout(device, phase, 'stable');
      assert.equal(active.rows, idle.rows);
      for (const button of idle.buttons) {
        assert.deepEqual(active.buttons.find(b => b.id === button.id), button);
      }
      for (const button of active.buttons) {
        for (const touch of active.touch) assert.equal(overlap(button, touch), 0);
        if (active.bar) assert.equal(overlap(button, active.bar), 0);
      }
    }
  }
  assert.equal(layout('modern', 'idle', 'stable').rows, 2);
  assert.equal(layout('compact', 'idle', 'stable').rows, 1);
});
test('adaptive layout moves existing controls when the modern phone needs another row', () => {
  const idle = layout('modern', 'idle', 'larger').buttons;
  const active = layout('modern', 'soaking', 'larger').buttons;
  for (const b of idle) {
    const next = active.find(n => n.id === b.id);
    assert.ok(Math.hypot(next.x - b.x, next.y - b.y) > 0);
  }
});
