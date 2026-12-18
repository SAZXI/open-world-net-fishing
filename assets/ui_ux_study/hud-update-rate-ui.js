const el = id => document.getElementById(id);
function draw() {
  const renderHz = Number(el('render').value);
  for (const option of el('rate').options) option.disabled = Number(option.value) > renderHz;
  if (Number(el('rate').value) > renderHz) el('rate').value = String(renderHz);
  const updateHz = Number(el('rate').value);
  const spec = NetTiming.windowSpec(.63, el('resist').checked);
  const result = HudUpdateRate.simulate({ renderHz, updateHz, width: Number(el('width').value), duration: spec.duration });
  const frame = HudUpdateRate.atTime(result, Number(el('scrub').value));
  el('time').textContent = `${frame.time.toFixed(3)} s`;
  for (const [id, progress] of [['actualTrack', frame.actual], ['shownTrack', frame.shown]]) {
    const track = el(id), window = track.querySelector('.window');
    window.style.left = `${(spec.center - spec.perfect) * 100}%`;
    window.style.width = `${spec.perfect * 200}%`;
    track.querySelector('.cursor').style.left = `min(${progress * 100}%, calc(100% - 4px))`;
  }
  el('metrics').textContent = `${(frame.lag * 1000).toFixed(1)} ms current lag · ${frame.distance.toFixed(2)} units behind. ` +
    `${result.updates} samples including endpoints · ${result.maxDistance.toFixed(2)} units maximum lag at render ticks.`;
}
for (const id of ['render', 'rate', 'width', 'resist', 'scrub']) el(id).addEventListener('input', draw);
draw();
