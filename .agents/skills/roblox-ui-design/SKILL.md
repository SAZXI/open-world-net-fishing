---
name: roblox-ui-design
description: >-
  Design, critique, prototype or implement player-facing UI, HUDs and menus for
  Drift Isles and Roblox games. Use for fishing feedback, inventory, shops,
  progression, navigation, responsive layouts, visual style and cross-input UX.
---

# Roblox UI and HUD design

Design for the player's current activity, camera view and input device. Preserve approved art direction and existing flows unless the request calls for a change.

## Start

1. Read the applicable workspace guidance. Inspect the relevant `src/` controllers and shared configs. Disk owns synced scripts. Consult the [reference atlas](../../../myrobloxgame/docs/06_References/Roblox%20Game%20UI%20and%20HUD%20Reference%20Atlas.md) and [game study map](../../../myrobloxgame/docs/06_References/Drift%20Isles%20Game%20UI%20and%20HUD%20Study%20Map.md) for directions and prior findings.
2. Identify the task, states, consequences, devices and concurrent overlays. Inspect current screens at gameplay distance when available. Separate observed behavior from assumptions.
3. Choose a visual direction that fits the world. Sketch the hierarchy in grayscale, then apply typography, color roles and component styles. Compare alternatives using the same task.
4. Specify input, feedback, interruption and recovery before implementation. Keep authoritative outcomes on the server. Follow existing remote contracts and update the contract note when schemas change.
5. Verify the requested result at relevant sizes and inputs. Report what was actually tested and remaining limits. Never save the Studio place without an explicit request.

## Read as needed

- [Visual patterns](references/visual-patterns.md) for style selection, genre references, typography, color and components.
- [Interaction patterns](references/interaction-patterns.md) for HUD priorities, state flows, accessibility and input ownership.
- [Roblox verification](references/roblox-verification.md) for implementation details, responsive testing and pitfalls.

## Decisions to preserve

- Keep casting targets, movement space and world landmarks visible. Give immediate actions the strongest hierarchy and move optional detail into panels.
- Use consistent meanings for color, icons, units, buttons and feedback. Pair critical colors with text or shape.
- Inspect compact layouts and actual rendered sizes. Respect safe areas, Roblox controls, touch movement zones and controller focus.
- Avoid blocking gameplay with decorative UI, overlapping interactive layers, ambiguous abbreviations, disappearing essential results and repeated motion.
- Treat portfolio designs as inspiration. Check current gameplay and platform documentation before claiming a pattern is official.
