"""Inspect fish animation configuration and model one conditional offset failure.

This reads source only. It does not execute Roblox or simulate its Animator.
"""
from pathlib import Path
import math, re

root = Path(__file__).resolve().parents[2]
util = (root/'src/StarterPlayer/StarterPlayerScripts/NetCasting/FishVisualRigUtil.luau').read_text(encoding='utf-8')
config = (root/'src/ReplicatedStorage/Shared/FishConfig.luau').read_text(encoding='utf-8')
profiles = {}
for name in ('Slender','Oval','Bottom','Disky','Spear','Flat'):
    block = re.search(r'\b'+name+r'\s*=\s*\{([^}]+)\}', util).group(1)
    def number(key):
        return float(re.search(r'\b'+key+r'\s*=\s*(?:math\.rad\()?([\d.]+)',block).group(1))
    gain, limit = number('gainRadPerRadSec'), math.radians(number('maxBendRad'))
    weights = [number(k) for k in ('midWeight','tailWeight','finWeight')]
    assert abs(sum(weights)-1)<1e-9
    bend = min(4*gain,limit)
    profiles[name] = [math.degrees(bend*w) for w in weights]
    print(f'{name}: yaw=4 rad/s, clamped bend {math.degrees(bend):.2f} deg, local offsets '+
          ', '.join(f'{math.degrees(bend*w):.2f}' for w in weights))

ids = dict(re.findall(r'\b(SwimLoop|FlopLoop)\s*=\s*"([^"]+)"',config))
assert len(ids)==2
print('Configured IDs:', ', '.join(f'{k} valid={bool(re.fullmatch(r"rbxassetid://[0-9]+",v))}' for k,v in ids.items()))
print('Explicit EvaluationThrottled guard in helper:', 'EvaluationThrottled' in util)
# Same-axis rotations multiply by adding angles. This is conditional on the
# Animator not replacing the previous result and on the target staying fixed.
one = profiles['Oval'][0]
print(f'Oval mid, 60 stale-base writes: {one:.2f} deg once vs {60*one:.2f} deg unwrapped.')
for fps in (30,60,120):
    turn = 0
    for _ in range(fps): turn += (4-turn)*(1-math.exp(-8.5/fps))
    assert abs(turn-4*(1-math.exp(-8.5)))<1e-10
    print(f'{fps} fps: smoothed yaw after 1 s {turn:.6f} rad/s')
