---
title: Current Build and Next Steps
status: active
area: production
updated: 2026-12-29
---

# Current Build and Next Steps

This is Fishnett’s current handoff. Use [[Release Validation Phases]] for sign-off criteria and [[Sprint Board]] for the work queue. Use [[Fishnett Research Implementation Plan]] for the active research priorities and deferred changes. Older reviews describe the build tested at the time, not current release status.

## Which file to open

| Source | Role | Verified |
|---|---|---|
| `Documents/NET FISHING GAME DEV.rbxl` | Authored local Studio place: use this for the playable map and imported art. | The Dec 27, 03:48 PHT save contains the Plot 01 shed/path assemblies and all 38 fish model templates listed below. Its 140 script paths, classes and sources matched the checked Argon source map (ignoring BOM/line endings). |
| `Fishnett.rbxl` at the repository root | Source-only Argon build, not an authored-map backup. | Its 140 scripts matched as well; it lacks the fish-model buckets and the Plot 01 geometry. |
| `src/` and `robloxgame.project.json` | Source of truth for synced Luau. | Keep the existing Argon host and port. Follow repository rules for Studio-only art, save and publish. |

The comparison above is against saved local files. It does not establish the state of an open Studio session or a published place.

The current open Edit place was checked separately on 27 December. Its 140 mapped scripts matched disk by normalized checksum. Its FishModels folders contained 56 hero models across Common, Uncommon, Unusual, Rare, Fine and DoubleRare. All 56 configured hero names resolved in their specified folders, each with at least one MeshPart and four Bones. All six distinct shadow names were present in ShadowModels. This inspection did not save the place or verify gameplay, deformation or asset ownership.

## Current status

| Area | Implemented or saved | Still open |
|---|---|---|
| [[Fish_Roster]] | 65 configured species. The open Edit place contains 56 hero models, including Fine and DoubleRare. The 56 configured hero names were found in the open place. The previously audited save contained 38. | Verify the newer assets in Fish Book, haul and showcase. Check each folder, rig, fallback and streaming behavior. Saving the open place remains a separate decision. |
| [[Sunny Island]] / [[Economy and Showcase System]] | Latest Studio edit report: the shed-free design was applied to all 12 plots with centered entrances, aquariums, net benches, fish crates, and Career & Stats signs. All plot pads were matched to Plot 01. | Save/reopen is unconfirmed. Aquarium popup fix passed the build but was not verified opening at runtime. Multiplayer, rejoin, and mobile tests remain paused. |
| [[Fishnett UI and HUD Design Plan]] | Harbor Signal and Playful Modern are the current direction. Desktop hotbar keys 1–5: Nets, Bag, Fish Book, Tasks, Map. Shop styling and the World Status redesign are in source. | Verify the integrated build on physical touch devices and on a controller, including shop transactions, sailing, and live World Event states. |
| [[Fishnett VFX Design Studies]] | Catch reveals scale by tier; only Double Rare and Super Rare get the signature Glowtide Crest. Low FX limits particles and skips the camera push; Reduced Motion keeps the reveal still. | Check live audio, camera restoration and performance on a low-end phone. |
| [[Fishnett VFX Design Playbook]] / [[Fishnett World Event Design Study]] | Source includes fragmented trailing ripples, Frost/Moss/Coral shapes, event sky and lighting profiles, warning hints and reduced-motion surface cues. Event audio studies are local renders. | Verify the effects in gameplay, including event transitions, overlapping casts and reduced motion. Event audio playback remains deferred. |
| [[Story System]] | Player-facing Story is deferred for release (`STORY_ENABLED = false`). Keep the episode IDs, backend progression and saved progress. | Do not re-enable dialogue or Journal/Replay as part of unrelated UI work. |
| [[Horizon Map Production Plan]] | Use the authored map as the baseline; treat art studies/proposals separately from playable layout. | Broader world changes, routes and device performance are not release-verified. |

## Recommended order

1. **First authorized visual preview:** compare world-event motion and casting readability from the same Sunny Island pier view. See [[Fishnett Research Implementation Plan]].
2. **Plot and persistence release gate:** resume only when authorized. Check the Plot 02 visitor aquarium, owner-only edits, inventory rejection and rejoin on a different plot.
3. **Target-device release gates:** check real-phone HUD, catch audio and performance, first-session progression, and fish asset integration. Keep device and persistence checks open until run.

Documentation only: no Studio playtest, sync, save, publish, or gameplay edit was performed for this update.
