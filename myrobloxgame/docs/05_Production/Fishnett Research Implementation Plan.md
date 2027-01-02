---
title: Fishnett Research Implementation Plan
status: active
area: production
updated: 2026-12-29
---

# Fishnett Research Implementation Plan

The nine Gemini reports are references, not specifications. Start with the existing game and make the smallest change that solves an observed problem. This pass updates project files only. Studio playtests, sync, saves, publishing, and live player data are out of scope until separately authorized. Read [[Source First Verification Checklist]] for implementation and evidence rules.

## Work queue

| Order | Work | Acceptance evidence |
|---|---|---|
| 1 | Mir: compare Clear, Rain, Fog, and Night from normal casting height on Sunny Island pier. Capture Glowtide, Night Drift, and Deep Frenzy from that same position and starting conditions. Include a full cycle of each, with event names cropped from the comparison. Codex: trace only the cue that fails through the existing client controller and propose one reversible fix. | An unlabeled review distinguishes sweep, glide, and double burst with a lull without relying on color. The net reticle, fish shadows, shoreline, and sailing landmark remain readable. Compare desktop and Low Effects at the shore; check the entire visible particle footprint, Reduced Motion, catch audio, and base weather restoration after clearing the event. |
| 2 | Codex: once plot testing resumes, reproduce the suspected Plot 01 display gate with two fresh local profiles on distinct plots. Open the Aquarium popup, equip a fish on Plot 02, and view it as a visitor. Test visitor edit rejection, full destination rejection, and reassignment. | Visitors can see fish but cannot alter them. Full transfers leave fish IDs and counts unchanged. A different owner never inherits the old public display. A separately approved isolated persistence test must prove the same fish ID follows the owner after rejoin; a memory-only test is not proof of saving. |
| 3 | Mir: watch a fresh player reach first cast, first sale, Rope, and first boat trip. Check the Harbor Signal HUD and catch confirmation on physical touch. Codex: collect matched desktop/phone traces for ordinary casting, one repeatable boat hitch, and the busiest event before optimizing. | Record elapsed time and where the player hesitates, not a modeled pacing target. Report frame time, spikes and memory separately from simulated layouts. Fix only a reproduced issue; keep the existing HUD and art where they work. |
| 4 | Mir: use species anatomy checks on the next fish batch. Codex: verify Blender re-import, then actual Roblox color, scale, rig/swim and hero fallback when Studio is in scope. | No unintended flat mouths or fin-root gaps; natural free tips are allowed. Approved meshes and existing shadow proxies are not replaced just to meet a triangle target. |

## Research decisions

| Report | Keep | Hold until evidence |
|---|---|---|
| Atmosphere | Fixed-camera comparisons; foreground readability before post effects. | Global preset replacements. Try fog start distance only if fog obscures the casting area. |
| Water and event VFX | Distinct movement; verify water-only visual coverage and cleanup. | Whole-ocean mesh rewrite, new shoreline systems, and changes to casting waterline or boat behavior. |
| Performance and QA | Trace the cause on real hardware before optimizing. | Generic draw-call/poly budgets and simulator-only performance sign-off. |
| Fish anatomy and import | Reference-led silhouette, closed mouth and fin roots, color/rig checks. | Redoing approved models or creating redundant gameplay shadows. |
| Onboarding and economy | Observe first cast, sale, net and boat milestones. | Economy tuning from sample numbers. Current NetConfig sets Rope to 30,000 Coins, not the modeled 24,000. |
| Event design and rewards | Keep destination/forecast and participation ideas as hypotheses. | Reward, timing, eligibility, and catch-odds changes. Review the existing Rain/Mist balance changes separately; don't silently revert them. |
| Islands and plots | Keep the open layout, central entrance, aquarium, net bench, fish crate, and future space. | The proposed 18 × 22 stud courtyard cannot fit the previously measured 54 × 16 stud tank footprint. Do not build a new plot template. |
| HUD, accessibility and audio | Check readability, touch, and whether the catch cue cuts through the event. | HUD or audio-graph rewrite. If the mix fails, lower event audio first. |
| Reliability and data | Reuse PlotAllocator, ownership checks, atomic inventory transactions and existing persistence. | A new plot allocator, a ten-plot cap, profile schema changes or a persistence-library replacement. Reproduce source-derived risks first. |

## Before touching the game

Check the exact authored place and whether its latest changes exist on disk. Do not restart an active Studio session or overwrite that place. Use a separate local copy for an approved preview and record source revision, build, sync, runtime, save/reopen, and physical-device evidence independently. Keep catch rules, rewards, ownership, waterline, and Argon settings unchanged during the first visual pass. Only change a confirmed failing cue; compare it against the same baseline before adopting it.
