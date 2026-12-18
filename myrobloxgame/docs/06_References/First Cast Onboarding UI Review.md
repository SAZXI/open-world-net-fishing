# First Cast Onboarding UI Review

## Scope

This is a source review of the first casting interaction in Drift Isles. It identifies questions for a usability test. No new-player session or device test was conducted for this review.

## Walk through the interaction

1. **Discover the action.** A new player needs to identify usable water and understand how to cast. The mouse preview draws a landing ring. Inspect the opening scene and HUD in play to establish whether the input instruction is visible before the first attempt.
2. **Aim.** The preview uses green for valid water and red for invalid surfaces. Nearby fish can influence the target. Color carries some of the meaning, so test with color-vision differences and check whether the ring’s shape or a text cue also communicates validity.
3. **Cast.** Mouse click and touch use Easy mode when idle with auto-cast off and a target position exists. Touch evaluates the tapped screen point. The continuous preview is hidden when mouse input is unavailable. The HUD also has a Challenge button. It starts a challenge cast while idle or submits the active timing window. Q provides the keyboard path.
4. **Recover.** The HUD maps the server’s no-water error to “Aim at water” and displays feedback for three seconds. A client target can also be absent, in which case the Easy input handler sends no cast request. An invalid surface can still have a target position, so a request may reach the server for validation. Test both a silent attempt and a server rejection.
5. **Recognize progress.** Observe whether players can distinguish casting, soaking and hauling and identify the outcome. Record what they say and do at each transition.

## Test plan

Invite a first-time player to catch a fish without explaining the controls. Ask them to think aloud when comfortable. Observe the first attempt, time to first successful haul, errors, requests for help and recovery. Record input device and viewport. Repeat with touch-only input and with a player who uses accessibility accommodations where possible.

After the attempt, ask what the ring meant, how they knew the cast started and what they would do after an unsuccessful attempt. Keep observed actions separate from interpretations. A small formative session can uncover issues but cannot establish population success rates.

## Design proposals

If players miss the first action, test a short contextual hint such as “Click water to cast” or “Tap water to cast,” adapted to the active input. If invalid taps cause confusion, test a brief explanation beside the interaction. Keep hints dismissible or remove them after a successful cast. Verify that hints do not cover touch controls or obscure the water.

The Challenge button is a separate route with a timing interaction. Its request can omit a target when the preview has none. The server can then search for a nearby shadow or reachable open water. Test whether newcomers understand the difference between that route and tapping water. The source does not establish which route they discover first.

### Observation matrix

| Situation | Record | Design question |
| --- | --- | --- |
| Mouse over water or land | Ring visibility, color and first click | Can the player identify a valid location before casting? |
| Touch-only play | First tap location, visible response and recovery | Can the player act without the continuous mouse preview? |
| No target position | Whether a request is sent and what the player expects | Does an apparently silent tap prompt a useful next action? |
| Challenge button or Q | Selected route, timing prompt and help needed | Can the player explain the timing step and its relationship to casting? |

Record the input method and whether the task was completed independently. Keep a server rejection separate from a client-side absence of a request. The matrix is a proposed study plan and has no participant results yet.

## Source references

- [Input handling](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/NetInputController.luau)
- [Aim preview](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/NetAimPreview.luau)
- [HUD feedback](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/NetHudController.luau)
- [Server casting](../../../src/ServerScriptService/NetCasting/NetCastingService.luau)
