# Fishnett skill index

Mir and Codex should use this index from the Fishnett checkout. Pick the smallest set that fits the task and open each linked `SKILL.md` before beginning that step. If the client does not display a skill in its picker, read its file directly from `.agents/skills/<name>/SKILL.md`. Load supporting references only as needed. The skill folders are the source of truth.

Skills do not grant permission to launch a playtest, sync or save the place, install plugins, publish, upload, or change Argon. Follow the latest user scope and the repository's [workspace rules](../../AGENTS.md). If a tool is missing, perform the checks that are available and label the rest as not run.

## Common Fishnett routes

- **Player base pilot:** `fishnett-map-building` for layout; `roblox-unit-testing` for assignment and transfers; `studio-playtest` for actual interaction, two-player permissions and rejoin; `mobile-ui-qa` plus `roblox-device-testing` for touch. Use `remote-contract-sync` only if a contract changes.
- **Fish or props from Blender:** `blender-stylized-craft` for authoring, then `blender-to-roblox` and `blender-roblox-qa` for delivery. For fish, review closed mouths and the distinct small-scale silhouette on a pilot before scaling a new look to the tier. Match color in Roblox, not just in a Blender render.
- **HUD, shop or catch feedback:** `roblox-ui-design` and `mobile-ui-qa`; add `animation-design` or `roblox-sfx-design` only when the task involves movement or sound.
- **Before handing work back:** report the skills used, actual verification, and remaining limitations. Use the release checklist only for a milestone or release gate.

## World and low-poly design

- [`fishnett-environment-atmosphere`](fishnett-environment-atmosphere/SKILL.md): Design and compare regional lighting, coastal weather, event skies and water-only effects.

- [`fishnett-map-building`](fishnett-map-building/SKILL.md): Fishnett map pilots, paths, fences, land and seabed. Start here for existing Studio geometry.
- [`reference-breakdown`](reference-breakdown/SKILL.md): Extract useful lessons from references without copying their layout or assets.
- [`poly-design`](poly-design/SKILL.md): Explore or critique stylized low-poly forms for Fishnett.
- [`roblox-lowpoly-design`](roblox-lowpoly-design/SKILL.md): Production design for Roblox props, buildings and modular environment pieces. Use instead of loading both low-poly design guides by default.

## Blender assets and import

- [`blender-stylized-craft`](blender-stylized-craft/SKILL.md): Build or revise editable Roblox fish and modular props.
- [`blender-to-roblox`](blender-to-roblox/SKILL.md): Prepare and verify Blender-to-Studio scale, pivots, materials and export.
- [`blender-roblox-qa`](blender-roblox-qa/SKILL.md): Check mesh integrity, color and shading, and animated FBX round-trips.
- [`blender5-rna-check`](blender5-rna-check/SKILL.md): Verify Blender 5.3 API and export options before authoring bpy code.
- [`blender-lpm-skill`](blender-lpm-skill/SKILL.md): Optional modeling techniques. This is Unity-oriented; use the Roblox pipeline for Fishnett exports.

## Gameplay and data

- [`add-game-content`](add-game-content/SKILL.md): Add fish, nets, boats, mutations or fishing zones.
- [`economy-balance-audit`](economy-balance-audit/SKILL.md): Measure reward pacing, prices and upgrade economics.
- [`remote-contract-sync`](remote-contract-sync/SKILL.md): Use only when RemoteEvents or payload schemas change.
- [`roblox-analytics`](roblox-analytics/SKILL.md): Plan or verify authorized onboarding and economy instrumentation.

## Interface, motion and sound

- [`roblox-ui-design`](roblox-ui-design/SKILL.md): Design HUD, prompts, shops and player-facing panels.
- [`mobile-ui-qa`](mobile-ui-qa/SKILL.md): Check safe areas, button size, input hints and modal overlap.
- [`animation-design`](animation-design/SKILL.md): Fish swims, casts, rigs, catch reveals and UI motion.
- [`roblox-sfx-design`](roblox-sfx-design/SKILL.md): Design and verify fishing, interface and ambient effects.

## Testing and performance

- [`roblox-unit-testing`](roblox-unit-testing/SKILL.md): Regression tests for Luau rules and transactions.
- [`studio-playtest`](studio-playtest/SKILL.md): Verify actual behavior in an authorized Studio session.
- [`roblox-device-testing`](roblox-device-testing/SKILL.md): Run Roblox device simulation; distinguish simulation from physical tests.
- [`roblox-network-testing`](roblox-network-testing/SKILL.md): Measure gameplay and replication under simulated network conditions.
- [`roblox-perf-profiling`](roblox-perf-profiling/SKILL.md): Use measured CPU, GPU and memory captures for performance problems.
- [`roblox-scene-analysis`](roblox-scene-analysis/SKILL.md): Find expensive scene objects and identify memory ownership.
- [`roblox-streaming`](roblox-streaming/SKILL.md): Investigate instance streaming only when explicitly in scope.

## Release and session close

- [`pre-publish-checklist`](pre-publish-checklist/SKILL.md): Milestone or release validation; following the checklist does not authorize publication.
- [`wrap-up-session`](wrap-up-session/SKILL.md): Close a development session and record evidence, bugs and next steps.
