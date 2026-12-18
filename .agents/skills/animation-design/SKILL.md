---
name: animation-design
description: >-
  Design, create, critique and troubleshoot animation for the Drift Isles Roblox
  fishing game and its Blender assets. Use for character acting, fish swims,
  casts, locomotion, rigs, procedural motion, effects, camera or UI motion,
  animation export and Roblox playback. Follow the requested scope for reviews,
  learning, implementation and delivery.
---

# Animation design

Produce readable, purposeful motion with clear timing, believable contacts and
reliable playback in the intended destination. Preserve approved designs and
editable sources. Inspect the current files and user references before editing.

## Choose the workflow

- For posing, timing, acting, drawing or staging, read [motion craft](references/motion-craft.md).
- For rigs, skinning, constraints, baking or transfer, read [rigs and delivery](references/rigs-delivery.md).
- For Roblox tracks, procedural motion, runtime events or performance, read [runtime](references/runtime.md).
- For detailed examples and exercises, consult `myrobloxgame/docs/06_References/Animation Study Guide.md` by section. The companion labs and tests live in `assets/animation_study/`. Blender studies live in `assets/blender/animation_study/`.

## Work and review

1. Establish the action, audience, camera, emotional intent, duration, frame rate, rig and destination. Check reference approvals and whether the request allows edits, export or publishing.
2. Block extremes and contact poses. Add breakdowns to define arcs, weight and intent. Review silhouettes at the actual viewing distance before polishing.
3. Refine timing and spacing, then overlap, follow-through and secondary motion. Check contacts in the support's coordinate space and verify loop seams in position and velocity.
4. Inspect the evaluated result at playback speed and frame by frame. Check the intended camera, interruptions and extreme poses. Compare against the reference and revise specific failures.
5. Verify the destination where authorized. Report what was tested, remaining limitations and source locations. Keep editable actions and reproducible settings.

## Avoid

- Uniform spacing, constant motion everywhere, excessive easing, arbitrary noise and simultaneous starts on every body part.
- Foot sliding, floating grips, broken silhouettes, implausible joint bends, drifting pivots and duplicate loop endpoints.
- Treating a viewport pose, successful export or local playback as proof of destination behavior.
- Baking over the editable rig, silently replacing approved assets or adding unrequested effects.
- Editing synced Studio scripts. Luau belongs under `src/`. Follow workspace rules for strict typing, cleanup and server authority. Never save the place without an explicit request. Publishing assets also requires authorization.
