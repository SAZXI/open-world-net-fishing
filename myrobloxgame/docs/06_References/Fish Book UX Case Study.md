# Fish Book UX Case Study

## Scope

This source-based review examines finding fish, understanding progress and claiming rewards in Drift Isles. It proposes design exercises. No game code was changed and no player or device testing was performed.

## Task and evidence

Imagine a player filtering the Fish Book to Sunny Island, looking for an undiscovered species and deciding whether to claim a reward. The [book controller](../../../src/StarterPlayer/StarterPlayerScripts/Economy/FishBookUiController.luau) filters the species grid by zone and rarity. Its discovery total and claimable amount are calculated across the book. The [inventory service](../../../src/ServerScriptService/Economy/PlayerInventoryService.luau) processes an All claim across discovered species and unlocked milestones. The request contains no filter.

| Step | Source behavior | Question to investigate |
| --- | --- | --- |
| Filter | Grid changes while the discovery total remains global | Does the player understand the scope of the total? |
| Inspect | Unknown species show a hidden name and a catch prompt | Can the player decide where to fish next? |
| Claim | Claim All includes eligible rewards outside the filter | Can the player predict what will be claimed? |
| Review | Journal shows completed episodes and pending entries | Can the player distinguish available from completed stories? |

## Findings and alternatives

1. **Reward scope** has a plausible consequence for trust. Try “Claim all book rewards” with a short explanation of its scope. Compare it with a filtered claim option, which would require a different server contract. Start by testing the wording while preserving current behavior.
2. **Discovery guidance** may be too general. Try showing the known zone and rarity alongside a concise hint. Preserve mystery around the species name. Check whether players can choose a destination without revealing information the game intends to hide.
3. **Progress hierarchy** could separate “Book discoveries” from a filtered result count. Compare this with a single global count plus a clear filter summary. The second option uses less space.
4. **Readability and focus** need device evidence. The controller uses small text for some details and rebuilds grid frames on refresh. Check text at actual display size and verify that keyboard or controller focus survives filtering and updates. Test mutation indicators without relying on color alone.

## Practice study

Use a paper mockup or an isolated prototype. Ask a participant to find a fish in a particular zone, explain what Claim All will include, then locate an unwatched journal episode. Avoid explaining the controls beforehand. Record their prediction, first action, completion and any confusion. Ask what they expected after each action. Obtain consent and avoid recording account details.

Compare the original wording and proposed wording using equivalent tasks and vary presentation order. Treat a small study as directional evidence. Check touch, keyboard and controller separately at compact and wide sizes. Record untested conditions explicitly.

## Decision exercise

Write a recommendation with the observed evidence, confidence, trade-off and next test. If players understand global claiming already, prioritize the largest observed obstacle. If they expect a filtered claim, test clearer scope wording before considering a new claim mechanism.
