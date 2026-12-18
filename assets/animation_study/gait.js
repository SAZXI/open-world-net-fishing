(function(root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.GaitStudy = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function() {
  'use strict';
  const defaults = { speed: 1.25, period: 0.8, stance: 0.62, hipHeight: 0.82,
    bob: 0.025, lift: 0.16, upper: 0.48, lower: 0.48 };
  const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
  const smooth = t => t*t*(3-2*t);
  function solveLeg(hip, target, upper, lower) {
    const dx = target[0]-hip[0], dy = target[1]-hip[1];
    const distance = Math.hypot(dx, dy);
    const ux = distance > 1e-10 ? dx/distance : 0;
    const uy = distance > 1e-10 ? dy/distance : -1;
    const reach = clamp(distance, Math.abs(upper-lower)+1e-8, upper+lower-1e-8);
    const along = (upper*upper-lower*lower+reach*reach)/(2*reach);
    const bend = Math.sqrt(Math.max(0, upper*upper-along*along));
    const knee = [hip[0]+along*ux-bend*uy, hip[1]+along*uy+bend*ux];
    const foot = [hip[0]+reach*ux, hip[1]+reach*uy];
    return { knee, foot, reachable: distance <= upper+lower && distance >= Math.abs(upper-lower),
      error: Math.hypot(foot[0]-target[0], foot[1]-target[1]) };
  }
  function deckTransform(p, t, moving) {
    if (!moving) return p.slice();
    const angle = 0.12*Math.sin(1.7*t), c = Math.cos(angle), s = Math.sin(angle);
    return [0.45*Math.sin(1.1*t)+c*p[0]-s*p[1], 0.16*Math.sin(1.7*t)+s*p[0]+c*p[1]];
  }
  function sample(t, options = {}) {
    const o = {...defaults, ...options};
    if (!(o.period > 0 && o.stance > 0 && o.stance < 1 && o.upper > 0 && o.lower > 0))
      throw new RangeError('Invalid gait parameters');
    const rootX = o.speed*t;
    const hip = [rootX, o.hipHeight + o.bob*Math.cos(4*Math.PI*t/o.period)];
    const legs = [0, 0.5].map(offset => {
      const cycle = t/o.period+offset, index = Math.floor(cycle), phase = cycle-index;
      const start = (index-offset)*o.period;
      const anchor = o.speed*(start+o.stance*o.period/2);
      const planted = phase < o.stance;
      const u = planted ? 0 : (phase-o.stance)/(1-o.stance);
      const target = planted ? [anchor, 0] :
        [anchor+o.speed*o.period*smooth(u), o.lift*Math.pow(Math.sin(Math.PI*u), 2)];
      return { phase, planted, anchor, target, ...solveLeg(hip, target, o.upper, o.lower) };
    });
    return { hip, legs };
  }
  const runDefaults = { speed: 2.1, period: 0.9, stance: 0.32, hipHeight: 0.78,
    lift: 0.24, upper: 0.48, lower: 0.48, gravity: 9.81 };
  function runSample(t, options = {}) {
    const o = {...runDefaults, ...options};
    if (!(o.stance > 0 && o.stance < 0.5 && o.period > 0 && o.gravity > 0))
      throw new RangeError('Running requires a positive flight interval');
    const step = o.period/2, contact = o.stance*o.period, flight = step-contact;
    const elapsed = ((t%step)+step)%step;
    let height;
    if (elapsed < contact) {
      const dip = o.gravity*flight*contact/(2*Math.PI);
      height = o.hipHeight-dip*Math.sin(Math.PI*elapsed/contact);
    } else {
      const air = elapsed-contact;
      height = o.hipHeight+o.gravity*air*(flight-air)/2;
    }
    const pose = sample(t, {...o, hipHeight: height, bob: 0});
    return {...pose, airborne: !pose.legs.some(leg => leg.planted), height};
  }
  return { defaults, runDefaults, solveLeg, deckTransform, sample, runSample };
});
