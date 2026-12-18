# NPC Quest UX Case Study

## Scope and task

This source-based review follows a player accepting a delivery quest, collecting fish and turning them in. The [quest interface](../../../src/StarterPlayer/StarterPlayerScripts/Economy/NpcQuestUiController.luau), [shared configuration](../../../src/ReplicatedStorage/Shared/NpcQuestsConfig.luau) and [inventory service](../../../src/ServerScriptService/Economy/PlayerInventoryService.luau) provide the evidence. No live playtest or production change was made.

| Stage | Current behavior | Question to test |
| --- | --- | --- |
| Discover | An available quest has a yellow exclamation mark above its NPC | Can a player distinguish it from other world markers? |
| Accept | The dialog shows the quest, dialogue, rewards and Accept Quest | Can a player explain the goal and reward before accepting? |
| Collect | An active quest has a question mark. The dialog shows matching fish in the bag and the required count | Does the player understand the matching rules and where to find fish? |
| Turn in | When enough matching fish are present, Turn In becomes available | Does the player expect which fish will leave the bag? |
| Complete | A result can show earned coins and XP, followed by Continue or Next Quest | Can the player distinguish the reward just earned from the next offer? |

## Design decisions

1. **Show consumption before commitment.** The server selects matching fish and removes their IDs on turn-in. The selection favors unmutated fish when the quest allows them, then lower value, weight and ID. The dialog describes the preference in a small note. A player may still want to keep a particular fish. Compare a concise explanation with a review showing the proposed fish. The latter needs a trustworthy preview and a policy for changes between preview and confirmation.
2. **Explain the requirement.** The count reflects matching fish in the bag. For a mutation or zone requirement, test whether the objective label and dialogue convey the rule. Consider a short requirement summary with a location hint where supported by the game data.
3. **Make readiness understandable.** The question mark changes color when ready. Consider a text or shape distinction as well, and test marker visibility among other signs. Keep progress available in the dialog.
4. **Handle changing state.** The server checks proximity and validates the active quest and matching fish. The client closes the dialog if the player moves away. If a request is rejected, explain the next action and preserve the quest context where possible. Explore pending feedback and how to recover if a response is delayed.

## Evaluation plan

Ask players to accept a quest, identify what qualifies, and explain which fish they expect to lose at turn-in. Include a bag containing a valuable mutated fish and ordinary matching fish. Observe whether they notice the selection rule and whether they would choose to proceed. Use a disposable test session for any actual turn-in.

Compare the existing note with a proposed review using equivalent tasks. Record independent completion, mistaken expectations, assistance and explanations. Check touch, keyboard and controller navigation and long labels at actual display sizes. Treat the proposed changes as hypotheses until players and device tests supply evidence.

## Handoff considerations

### Visual concept

![Quest turn-in review concept](../../../assets/ui_ux_study/research/quest-review-concept.png)

This rendered concept uses fictional bag contents. The review groups the selected fish, retained mutated fish and reward before the explicit turn-in action. The amber action has greater visual weight than Back. The scene is illustrative and the mockup is not a Roblox implementation.

Try the [interactive review](../../../assets/ui_ux_study/quest-review.html). Use Practice controls to remove an ordinary fish while submitting. Review the changed selection before confirming again. The simulation can then include a mutated fish, which the review identifies explicitly. Reset to try the normal path. The simulated authority recomputes selection and rejects an outdated revision. This conservative rule is a design proposal.

The image was inspected at its native size. Check text and controls again at actual mobile sizes, with long labels and controller focus. A real preview must reflect server-validated selection and handle inventory changes. Regenerate the image with `& './assets/ui_ux_study/research/render-quest-review.ps1'` from the workspace root.

The interactive version uses wrapping rows with explicit mutation labels and fish weights and values. Its hidden-state styling keeps the list out of view when the review is unavailable. Automated checks cover the model, selected DOM updates, routes and specified color pairs. Browser rendering, screen-reader announcements and physical input still need verification.

If a preview is adopted, define how the server validates the chosen fish and handles inventory changes. Keep the existing server authority over consumption and rewards. Decide how the interface presents a stale preview, rejection and successful completion. Review the remote contract documentation if a payload changes.
