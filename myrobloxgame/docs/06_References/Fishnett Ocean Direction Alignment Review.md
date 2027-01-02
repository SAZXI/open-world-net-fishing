# Fishnett Ocean Direction Alignment Review

## Decision

**Keep V7 as the visual baseline.** Felix rejected V8's texture. The V9, V9B and V9C experiments did not show a convincing improvement in the captured pier and grazing views. V9C preserved the nearby seam removal and produced a calmer shore, but its highlights still read as smooth bands. No directional candidate is approved.

## Why V8 missed the direction

V8's normal image came from anisotropic noise in UV space, independently of the analytic wave phases. The mesh uses approximately `U=x/64, V=z/64` with a small UV warp. Increasing U follows +X and increasing V follows +Z. The UV basis has opposite handedness to the upward surface normal. Roblox uses OpenGL tangent-space normal maps. The exact rendered green-channel sign was not calibrated in isolation, so a green-channel inversion is not established.

The texture sampled at `UV + (0.013, 0.007)t`. A fixed texture feature therefore travelled approximately `(-0.832, -0.448)` studs/s before the local UV warp. The dominant swell propagates along `(0.963, 0.270)` at a phase speed near 24.7 studs/s for the 120-stud wave. The noise has no single propagation direction, and its image-axis stretch does not enforce a crest tangent perpendicular to that swell. A single drifting map cannot reproduce the different phase speeds of the wave components.

## Directional experiments

The V9 family uses world-space analytic derivatives for normals, with flat color and roughness maps and no tangent-space normal image. Each fine wave's phase is `k(D·p)-sqrt(32k)t+offset`; its crest tangent is perpendicular to `D`. Small deterministic noise perturbs phase and its gradient. V9B added intermediate scales. V9C also displaced the surface with 32- and 24-stud components. The continuous V7 grid and far-edge fade remain in use.

V9C's [field](../../../assets/ocean_mesh_gate_v9/DirectionalField.V9C.luau) exposes `Field.Config` for `ShoreDistance` (160 studs), `ShoreScale` (0.16), and the two travelling envelope strengths and base. Shore distance is the XZ distance to the rectangular lab island footprint. It is a distance approximation, not a bathymetry or breaking-wave simulation. Smoothstep makes attenuation gradual. Two slow travelling envelopes vary the swell amplitude continuously; the wave list controls lengths, directions, amplitudes and phases. The coarse-grid attenuation derivative is not included in the normals, so distant transition shading remains an approximation.

## Studio evidence

The verified local `FISHNETT WATER PROTOTYPE.rbxl` ran the candidates in memory. V7 and each candidate used the same fixed relative cameras and normal-speed playback. The captures have different phases and are not frozen-phase pairs.

| Check | Result |
|---|---|
| V9 | Runtime created one 9,025-vertex PBR surface. Pier, overhead and grazing captures showed subtle changes, with no convincing improvement over V7. |
| V9B | Pier and grazing still looked smooth. An early sample averaged about 26 ms per update with a 68 ms peak. |
| V9C | Pier and grazing showed a calm nearshore and no visible nearby join. One sample averaged 24.0 ms over 54 updates, peak 34.3 ms. The low-angle highlight remained broad. |
| V7 | Earlier sampled means were about 12–13 ms per update. Different runs and short samples make these indicative CPU timings, not a controlled GPU or device benchmark. |
| Motion | Playback and changing update counters were observed. Video capture failed when the dedicated transport closed; no V9C motion clip or repeated vertex measurement was obtained. |
| Persistence and devices | No candidate was saved or reopened. No physical-device or GPU profile was run. |

### Matched views

![V7 pier](../../../assets/ocean_mesh_gate_v9/V7PierB.jpg)

![V9C pier](../../../assets/ocean_mesh_gate_v9/V9CPier.jpg)

![V7 grazing](../../../assets/ocean_mesh_gate_v9/V7LowB.jpg)

![V9C grazing](../../../assets/ocean_mesh_gate_v9/V9CLow.jpg)

## Studio state

The dedicated connection returned `Transport closed` during the final capture attempt. The last confirmed state was Play in the isolated lab with V9C active. Cleanup and stopping Play could not be confirmed. No save was issued. Once the connection returns, verify the exact lab identity, stop only that lab's Play, remove the temporary V9/V9B/V9C renderer and field instances created for this test, and re-enable `OceanContinuousRendererV7`. Keep the original saved prototype untouched. The candidate sources and captures remain on disk as evidence only.
