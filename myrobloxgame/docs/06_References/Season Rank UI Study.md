# Season Rank UI Study

Source-based design exercise for Drift Isles. The [record board controller](../../../src/StarterPlayer/StarterPlayerScripts/Economy/RecordBoardUiController.luau) and [season rules](../02_Systems/Seasonal%20Ranked%20Fishing.md) are the starting points. The observations below describe code paths. No live player sessions or rendered measurements were performed for this review.

## Player goals

1. Find the current division and understand progress toward the next one.
2. Understand why a haul earned no rank points and what action can change that.
3. Distinguish a personal rank from a global position and understand the monthly reset.

## Evidence and questions

| Source observation | Possible experience | How to verify |
| --- | --- | --- |
| `refreshSeasonRank` uses Bronze 1 and zero RP when `latestSeasonState` is absent. It can run before the sync response. | A player with a higher rank might briefly read the defaults as their real result. | Delay the sync in a disposable test session. Ask a returning player what rank the screen reports before and after the response. |
| The 122-unit summary puts rank, month and scale, theme, RP, bar, status, peak and best into one card. Status text is wrapped into a fixed 32-unit region. | Long status text could be hard to read at small sizes. | Measure rendered text at compact viewports and with long names. Ask players to explain the next action and distinguish peak from current rank. |
| `makeStatRow` truncates the right-hand label at the end. The thresholds row joins multiple abbreviated tiers and values. | Some thresholds could be hidden in the available width. | Inspect the rendered row and ask players to find a specified threshold. Check whether another route exposes the full information. |
| `refreshRecapModal` shows a separate frame when a pending recap arrives. Continue hides it and sends an acknowledgement. The Escape handler checks the record-board modal. | A recap may interrupt play, and its dismissal options may be unclear to keyboard or controller users. | Trigger a pending recap with the board closed. Test focus, Continue, Escape, touch and return to play. Check behavior when acknowledgement is delayed. |
| Season state and leaderboard updates can call `refreshSeasonRank`, which clears and rebuilds the scroll pane's children. | A refresh could disrupt reading position or focus. | Scroll partway down the board during an update. Record scroll position and focus before and after. |

## Proposed layout

Show the season name and UTC end date above the current division. Place current RP, next threshold and progress together. Give the current earning rule its own sentence, such as “Auto mode earns no RP at this division. Use Challenge to earn RP.” Show peak and career best in a secondary detail group. Put global position and cutoff with the leaderboard and explain that positions can change.

While waiting for the first state, show “Loading season rank.” If a request fails or times out, offer a retry and distinguish unavailable data from a genuinely empty leaderboard. For a recap, group last month and the new starting division under separate headings. Preserve the acknowledgement behavior and verify that a failed acknowledgement can recover.

These are proposals. Validate wording against the actual rules for each division, including the Gold cap, shield and Netmaster cases.

## Test plan

The [season study prototype](../../../assets/ui_ux_study/season-study.html) demonstrates proposed loading, unavailable standings and recap acknowledgement states with fictional data. Start a scenario, fail loading, retry, then compare empty and unavailable standings. In the Platinum scenario, simulate an acknowledgement failure and retry. The prototype is independent of Roblox and has no persistent server.

Use a new player and a returning player with a high rank as distinct study contexts. Include touch, keyboard and controller sessions where available. Give tasks without naming controls.

- “Find how close you are to your next division.” Record the answer, path and assistance.
- “Your last haul earned no rank points. What would you try next?” Record the explanation and action chosen.
- “Find what changed when the month reset.” Record whether the player distinguishes seasonal and permanent progress.
- “Find the current global cutoff.” Record whether the player mistakes it for their own rank.

Compare the existing and proposed layouts with matched data, including loading, empty and long-text states. Record build, device, viewport, input, observed outcome and uncertainty. Do not infer prevalence from a small qualitative sample. No game scripts or place files were changed by this study.
