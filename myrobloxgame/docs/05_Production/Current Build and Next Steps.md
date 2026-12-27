---
title: Current Build and Next Steps
status: active
area: production
updated: 2026-12-27
---

# Current Build and Next Steps

This is Fishnett’s current handoff. Use [[Release Validation Phases]] for sign-off criteria and [[Sprint Board]] for the work queue. Older reviews describe the build tested at the time, not current release status.

## Which file to open

| Source | Role | Verified |
|---|---|---|
| `Documents/NET FISHING GAME DEV.rbxl` | Authored local Studio place: use this for the playable map and imported art. | The Dec 27, 03:48 PHT save contains the Plot 01 shed/path assemblies and all 38 fish model templates listed below. Its 140 script paths, classes and sources matched the checked Argon source map (ignoring BOM/line endings). |
| `Fishnett.rbxl` at the repository root | Source-only Argon build, not an authored-map backup. | Its 140 scripts matched as well; it lacks the fish-model buckets and the Plot 01 geometry. |
| `src/` and `robloxgame.project.json` | Source of truth for synced Luau. | Keep the existing Argon host and port. Follow repository rules for Studio-only art, save and publish. |

The comparison above is against saved local files. It does not establish the state of an open Studio session or a published place.

## Current status

| Area | Implemented or saved | Still open |
|---|---|---|
| [[Fish_Roster]] | 65 configured species. The authored save has 10 Common, 10 Uncommon, 9 Unusual and 9 Rare templates. The nine Rare models each have one MeshPart and four Bones, and all 38 hero mappings (including the 9 Rare heroes) are now wired in `FishConfig` and resolve in Studio Edit mode (`38/38` hero, `65/65` shadow). | Verify the nine Rare assets in Play Solo (Fish Book, haul, and showcase) and consider switching their `ModelStreamingMode` from `Default` to `Atomic` to match Common/Uncommon/Unusual. No shadow, catch odds or tier changes were made. |
| [[Sunny Island]] / [[Economy and Showcase System]] | Plot 01 only: Open Net Shed, branching sand approach, open-entry perimeter treatment, net bench, 20-fish catch crate, and one glass-front aquarium over three logical showcase slots. Existing allocator assigns a free plot on join; the owner sign and station data follow the assigned player. | Latest pilot was not tested in multiplayer, through a rejoin, or on mobile. No rollout to the other 11 plots. Review the display payload before release. |
| [[Fishnett UI and HUD Design Plan]] | Harbor Signal and Playful Modern are the current direction. Desktop hotbar keys 1–5: Nets, Bag, Fish Book, Tasks, Map. Shop styling and the World Status redesign are in source. | Verify the integrated build on physical touch devices and on a controller, including shop transactions, sailing, and live World Event states. |
| [[Fishnett VFX Design Studies]] | Catch reveals scale by tier; only Double Rare and Super Rare get the signature Glowtide Crest. Low FX limits particles and skips the camera push; Reduced Motion keeps the reveal still. | Check live audio, camera restoration and performance on a low-end phone. |
| [[Story System]] | Player-facing Story is deferred for release (`STORY_ENABLED = false`). Keep the episode IDs, backend progression and saved progress. | Do not re-enable dialogue or Journal/Replay as part of unrelated UI work. |
| [[Horizon Map Production Plan]] | Use the authored map as the baseline; treat art studies/proposals separately from playable layout. | Broader world changes, routes and device performance are not release-verified. |

## Recommended order

1. **Finish the Rare visual integration.** Wire only the nine imported hero models. Keep fish IDs, shadow families, fishing rules and the existing 29 hero mappings unchanged. Confirm all nine resolve; log fallback behavior and visual checks.
2. **Resume Plot 01 QA only when approved.** Use two local clients first: distinct automatic assignments, only the owner can store or edit fish, full-destination rejection leaves both inventories unchanged, and rejoining restores fish to the player rather than the old plot. Check station prompts and paths on touch before deciding on wider rollout.
3. **Pass release gates against the same authored baseline.** Test phone/controller layout, cast/reveal/market, sailing and routes, and check asset permissions, live persistence and staging rollback. Keep physical-device and live checks open until run.

Documentation only: no Studio playtest, sync, save, publish, or gameplay edit was performed for this update.
