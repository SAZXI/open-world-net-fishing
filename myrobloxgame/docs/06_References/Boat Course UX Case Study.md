# Boat Course UX Case Study

## Scope

This is a source-based design review of the fishing game's boat course panel. It proposes practice improvements. No game behavior has been changed or verified in a play session.

## Task and evidence

A player wants to sail to a fishing destination, understand who controls the boat and take over safely. The [boat UI controller](../../../src/StarterPlayer/StarterPlayerScripts/Boats/BoatUiController.luau) builds the Set Course panel and displays status, waypoint buttons and cancellation. The [drive controller](../../../src/StarterPlayer/StarterPlayerScripts/Boats/BoatDriveController.luau) starts a route only with an active seat and hull, clears it on manual input and reports arrival. The [boat configuration](../../../src/ReplicatedStorage/Shared/BoatConfig.luau) supplies destination names and zones.

| State | Source behavior | Design question |
| --- | --- | --- |
| Manual helm | Panel shows Manual Helm, with WASD on the non-touch-only branch | Can a new player identify the available controls on their device? |
| Course active | Destination and rounded distance appear, the selected button changes color and Cancel Course appears | Can players tell that steering is automatic and find how to stop it? |
| Manual override | Manual input clears the route and a toast says Manual helm engaged | Is the transition apparent if the toast is missed? |
| Arrival | Autopilot clears and the toast says Arrived at destination! Ready to cast. | Can players identify which destination they reached after the toast disappears? |
| Seat exit | Driving stops and the panel is hidden | On reboarding, do players expect the previous route to resume? |

## Review findings

1. The active status shows a destination and distance without an explicit Auto-sailing label. A player may infer that the distance is merely a marker. Try a persistent mode label and a visible instruction to steer to take over.
2. Waypoint selection is distinguished by background color in the source. Add a selected indicator with text or shape and check it against the scene and other states.
3. The status uses a fixed 14-pixel height, 10-pixel text and end truncation. Waypoint rows use 11- and 9-pixel text. Check actual rendered readability, touch targets and long names at small viewport sizes before choosing new dimensions.
4. The reported distance is flat distance to the final route point. A route can include intermediate legs. Label it as direct distance if players interpret it as remaining travel distance. Test whether an estimate would help before adding one.

These are hypotheses from code inspection. Runtime scaling, other HUD layers, controller focus and real player interpretation remain unverified.

## Practice a revision

Sketch two versions at the same size. In one, retain the current information hierarchy. In the other, show Auto-sailing, the destination, direct distance and a Cancel course action. Include the manual state and a version with a long destination name. Keep the boat view visible.

The [mode exercise](../../../assets/ui_ux_study/boat-mode.html) lets you compare destination-only and explicit status, then simulate steering, cancellation, arrival and leaving the seat. It uses fixed example distance and simplified events. It does not simulate the game's physics or establish usability. Run the study server with `node assets/ui_ux_study/serve.cjs` and open `/boat-mode.html` at the printed address.

The [responsive HUD prototype](../../../assets/ui_ux_study/boat-hud.html) applies the proposal to a static illustrated scene. The mode heading carries the primary information, the destination and direct distance form the supporting line, and cancellation stays available while sailing. On narrow screens the panel occupies the available width beneath the scene area. The separate simulator represents steering and arrival events. The design uses web controls and illustrative dimensions, so Roblox scaling and physical input still require testing.

## Reflow exercise

Review the HUD at a wide viewport and at 320 CSS pixels. At the narrow breakpoint the illustration becomes a separate banner and the controls occupy the available width. Check the longest destination, the active status, cancellation and the simulator controls with enlarged text. Record whether any information or action requires horizontal scrolling.

The [W3C explanation of Reflow](https://www.w3.org/WAI/WCAG22/Understanding/reflow.html) describes the 320 CSS pixel width for vertically scrolling web content and 256 CSS pixel height for horizontally scrolling content. A two-dimensional exception applies to the relevant content, such as a map or a data table, when its meaning or use requires that layout. Surrounding headings, instructions and controls still need review. The [request table exercise](../../../assets/ui_ux_study/requests.html) keeps its table in a scrolling region while the surrounding controls can reflow.

Test text enlargement separately and inspect keyboard focus as you scroll. This source-based design has not been checked in a rendered browser at these sizes. The web criterion does not establish a Roblox conformance result.

Ask a consenting participant to sail to a destination, explain who is steering, take over and then start another course. Do not name the controls in the task. Record independent completion, mistaken actions, whether the mode was correctly understood and any assistance. Repeat with touch, keyboard and controller where available. Record device and viewport, and mark untested conditions explicitly.

Compare observations with the hypotheses. If a participant misses takeover, revise the instruction or its placement and retest. Avoid treating a successful source review as evidence of runtime usability.
