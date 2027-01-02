# Fishnett Ocean V10 Optimization Plan

## Scope and gates

Use only the isolated local water prototype. Keep V7 as the visual baseline, V9C as the numerical control, and the original saved place untouched. Work in separate lab source files. No production sync, publishing, desktop controls, or changes to gameplay, boats, foam or atmosphere.

1. Verify the Studio filename, Edit/Play state and lab markers. Recover only temporary instances created in the previous pass. If the bridge is closed, work offline and record the limitation.
2. At identical camera, phase, graphics settings and 10 Hz, compare V7 and V9C. Measure field evaluation, position writes, normal writes, allocation/GC indicators and whole-frame time separately. Collect repeated p50, p95 and peak samples.
3. Reuse buffers and compact active terms before changing appearance. Compare height and normals at fixed times against V9C. Preserve topology, phase, update rate and seam behavior. If writes dominate, evaluate a continuous shared-edge LOD separately.
4. After numerical equivalence, test one visual change at a time. Retain gradual shore attenuation and travelling swell envelopes. Compare aligned smaller waves against V7 at pier, overhead, grazing and open-water views, at fixed phase and normal speed. Reject changes without visible benefit.
5. Check native fallback and retry, low/high graphics and mobile emulation where available. Report actual frame timings separately from script timings. Save only a uniquely named offline candidate if needed. Save/reopen and physical-device acceptance require separate evidence.

## Acceptance

No visible new join, phase reset or repetitive sheen. V7-like update cost is a target, measured in the same session. Felix reviews the visuals before any rollout. Record source, build, runtime, persistence and device status independently.
