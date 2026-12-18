# UX Writing Feedback Practice

## Identify the communication need

UX writing gives people the words they need to understand a state and choose an action. For errors, identify what happened, what remains true and what the person can do next. Keep the game’s voice consistent and make the tone calmer and more direct when progress is interrupted.

The [casting HUD](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/NetHudController.luau) maps server codes to short messages and displays feedback for three seconds. The [casting service](../../../src/ServerScriptService/NetCasting/NetCastingService.luau) determines when the codes are emitted. The alternatives below are proposals for practice.

| Code and current message | Proposed wording | Reason and caveat |
| --- | --- | --- |
| NO_WATER_IN_RANGE · Aim at water | Aim at nearby water to cast. | Adds the reach constraint. Check whether players can identify the reachable area. |
| TETHER_BROKEN · Moved too far | Cast ended. Stay near the net. | Explains the consequence and a recovery action. Test whether the net’s position is visible. |
| BOAT_MOVING_TOO_FAST · Slow down | Slow the boat to cast. | Names what to slow and why. Verify who can control the boat in this context. |
| BUSY · Already casting | Finish or cancel the current cast. | Suggests choices. Check that cancellation is available in the current phase. |
| INVALID_NET · Invalid net | Net unavailable. Check your equipped net. | Avoids exposing an internal code. Confirm the actual recovery path before using this copy. |
| INVENTORY_FULL · Bag full — sell fish to keep casting | Bag full. Sell fish to keep casting. | Separates the problem and action. Confirm whether other ways to free space should be mentioned. |

## Test comprehension

1. Show a message in its actual scene and input context. Ask what happened and what the player would do next.
2. Compare the current and proposed wording using equivalent tasks. Avoid telling participants which wording is preferred.
3. Record correct explanations, recovery actions, time to recovery and requests for help. Include people using touch and people who need more reading time.
4. Check the message against the actual server state. If the system cannot establish a cause, use neutral wording and a safe next step.

## Review presentation

Longer messages can wrap, obscure the scene or disappear before they are read. Try enlarged text and translated strings. Test whether feedback can remain available until the player acts or dismisses it. Any longer display must coexist with other important status messages. Avoid relying on color or sound alone.

For practice, rewrite one message in plain language for a first-time player. Explain the evidence behind every suggested action and identify a case where that action is unavailable. Revise after a comprehension test.
