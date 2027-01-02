// Original procedural studies. Run with Node.js 18 or later.
import { mkdirSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const out = join(dirname(fileURLToPath(import.meta.url)), 'renders');
mkdirSync(out, { recursive: true });
const rate = 48000;
const tau = 2 * Math.PI;
let seed = 83021;
function noise() {
  seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
  return seed / 2147483648 - 1;
}
function buffer(seconds) { return new Float64Array(Math.round(seconds * rate)); }
function add(dst, src, at = 0, gain = 1) {
  const start = Math.round(at * rate);
  for (let i = 0; i < src.length && i + start < dst.length; i++)
    if (i + start >= 0) dst[i + start] += src[i] * gain;
}
function filteredNoise(seconds, cutoff, envelope) {
  const a = 1 - Math.exp(-tau * cutoff / rate);
  let state = 0;
  return Float64Array.from(buffer(seconds), (_, i) => {
    const t = i / rate;
    state += a * (noise() - state);
    return state * envelope(t, seconds);
  });
}
function tone(seconds, frequency, envelope) {
  let phase = 0;
  return Float64Array.from(buffer(seconds), (_, i) => {
    const t = i / rate;
    phase += tau * (typeof frequency === 'function' ? frequency(t) : frequency) / rate;
    return Math.sin(phase) * envelope(t, seconds);
  });
}
const decay = (t, d) => Math.min(1, t / 0.002) * Math.exp(-5 * t / d) * Math.min(1, (d-t)/0.015);
const swell = (t, d) => Math.sin(Math.PI * t / d) ** 2;
function splash(size) {
  const d = 0.45 + 0.45 * size;
  const b = buffer(d);
  add(b, filteredNoise(d * 0.65, 2200 + 800 * size, decay), 0, 1.8);
  add(b, tone(0.15 * size, t => 150 - 350 * t, decay), 0, 0.30 * size);
  for (let k = 0; k < Math.round(8 * size); k++) {
    const at = 0.06 + (noise()+1)/2 * d * 0.65;
    const f = 900 + (noise()+1)/2 * 1600;
    add(b, tone(0.035, t => f + 2500*t, decay), at, 0.035 * size);
  }
  return b;
}
function rope() {
  const b = buffer(0.55);
  add(b, filteredNoise(0.34, 1300, swell), 0, 0.95);
  add(b, filteredNoise(0.08, 6000, decay), 0.27, 0.65);
  add(b, tone(0.10, t => 260 - 800*t, decay), 0.27, 0.12);
  return b;
}
function ui(base) {
  const b = buffer(0.28);
  add(b, tone(0.14, base, decay), 0, 0.45);
  add(b, tone(0.12, base * 1.5, decay), 0.045, 0.22);
  return b;
}
function catchCue() {
  const b = buffer(1.15);
  for (const [at, f] of [[0, 523.25], [0.12, 659.25], [0.25, 783.99]]) {
    add(b, tone(0.72, f, decay), at, 0.28);
    add(b, tone(0.40, f*2, decay), at, 0.055);
  }
  return b;
}
function shore() {
  // Periodic oscillators and circular noise filtering keep the boundary continuous.
  const b = buffer(6);
  let state = 0;
  const raw = Float64Array.from(b, () => noise());
  const a = 1 - Math.exp(-tau * 950 / rate);
  for (let i = 0; i < raw.length; i++) state += a * (raw[i] - state);
  for (let i = 0; i < b.length; i++) {
    state += a * (raw[i] - state);
    const u = i / b.length;
    const wash = 0.50 + 0.23*Math.cos(tau*2*u) + 0.14*Math.sin(tau*3*u);
    b[i] = state * wash * 1.5 + 0.012*Math.sin(tau*48*u);
  }
  return b;
}
function save(name, samples) {
  let peak = 0, sum = 0;
  for (const x of samples) { peak = Math.max(peak, Math.abs(x)); sum += x*x; }
  const gain = peak > 0.9 ? 0.9 / peak : 1;
  const wav = Buffer.alloc(44 + samples.length * 2);
  wav.write('RIFF', 0); wav.writeUInt32LE(wav.length-8, 4); wav.write('WAVEfmt ', 8);
  wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22);
  wav.writeUInt32LE(rate, 24); wav.writeUInt32LE(rate*2, 28);
  wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34); wav.write('data', 36);
  wav.writeUInt32LE(samples.length*2, 40);
  samples.forEach((x, i) => wav.writeInt16LE(Math.round(Math.max(-1, Math.min(1, x*gain))*32767), 44+i*2));
  writeFileSync(join(out, name+'.wav'), wav);
  return { name, seconds: +(samples.length/rate).toFixed(3), peak: +(peak*gain).toFixed(4),
    rms: +(Math.sqrt(sum/samples.length)*gain).toFixed(4), gain: +gain.toFixed(4) };
}

// One-shot world event textures for the listening study.
function renderWorldEvents() {
  const glow = buffer(1.3);
  add(glow, filteredNoise(1.25, 1750, swell), 0, 0.42);
  add(glow, tone(0.66, t => 760 + 240 * t, decay), 0.32, 0.17);
  add(glow, tone(0.25, t => 1500 + 500 * t, decay), 0.43, 0.065);

  const drift = buffer(1.55);
  add(drift, filteredNoise(1.5, 680, swell), 0, 0.5);
  add(drift, tone(0.9, t => 360 - 85 * t, swell), 0.18, 0.105);
  add(drift, tone(0.46, t => 570 - 160 * t, decay), 0.61, 0.11);

  const frenzy = buffer(1.35);
  add(frenzy, filteredNoise(1.22, 390, swell), 0, 0.57);
  for (const [at, frequency] of [[0.26, 245], [0.43, 315], [0.55, 390]]) {
    add(frenzy, tone(0.3, t => frequency + 180 * t, decay), at, 0.12);
    add(frenzy, filteredNoise(0.12, 1450, decay), at, 0.3);
  }

  const storm = buffer(1.65);
  add(storm, filteredNoise(1.58, 1100, swell), 0, 0.46);
  add(storm, filteredNoise(0.62, 510, decay), 0.44, 0.65);
  add(storm, tone(0.85, t => 155 - 70 * t, decay), 0.45, 0.19);
  return Object.entries({
    'event-glowtide': glow, 'event-night-drift': drift,
    'event-deep-frenzy': frenzy, 'event-storm-surge': storm,
  }).map(([name, samples]) => save(name, samples));
}

if (process.argv.includes('--world-events')) {
  console.table(renderWorldEvents());
} else {
const clips = {
  'water-small': splash(0.4), 'water-cast': splash(1), 'water-large': splash(1.7),
  'rope-release': rope(), 'ui-select': ui(520), 'ui-confirm': ui(740),
  'catch-reveal': catchCue(), 'shore-loop': shore()
};
// Separate layers let the listener study the contribution of each component.
clips['layer-water-body'] = filteredNoise(0.60, 2600, decay);
clips['layer-water-impact'] = tone(0.15, t => 150 - 350*t, decay).map(x => x*0.30);
const droplets = buffer(0.60);
for (let k = 0; k < 9; k++) {
  const at = 0.04 + k*0.052;
  const f = 1000 + (noise()+1)*700;
  add(droplets, tone(0.035, t => f+2500*t, decay), at, 0.08);
}
clips['layer-water-droplets'] = droplets;
const mix = buffer(3.5);
add(mix, clips['rope-release'], 0.15);
add(mix, clips['water-cast'], 0.55);
add(mix, clips['catch-reveal'], 1.7);
clips['cast-sequence'] = mix;
const metrics = Object.entries(clips).map(([name, samples]) => save(name, samples));
writeFileSync(join(out, 'metrics.json'), JSON.stringify({ sampleRate: rate, clips: metrics }, null, 2)+'\n');
console.log(JSON.stringify(metrics, null, 2));
}
