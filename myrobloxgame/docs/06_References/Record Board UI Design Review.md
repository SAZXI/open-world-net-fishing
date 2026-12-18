# Record Board UI Design Review

## Scope

This review covers [RecordBoardUiController](../../../src/StarterPlayer/StarterPlayerScripts/Economy/RecordBoardUiController.luau) and [ResponsiveHud](../../../src/StarterPlayer/StarterPlayerScripts/ResponsiveHud.client.luau). The geometry estimates are conditional on the stated assumptions. A desktop Studio session checked the visible board and tab clicks. No player study was performed.

## Player tasks

| Task | Information needed | Source observation |
| --- | --- | --- |
| Check personal progress | License, collection completion and personal records | My Records presents seven labeled rows. |
| Compare server records | Category, holder and value | Server Board separates crowns and standings. |
| Understand season rank | Current rank, progress, limits and next action | Season Rank combines a progress card, status and global standings. |
| Understand rollover | Previous result, starting rank and retained progress | A separate recap has a Continue button and sends an acknowledgment. |

## Risks to investigate

The board opens with a 540 × 430 offset size. ResponsiveHud lists RecordBoardHUD among managed interfaces and attaches a UIScale. If the scale applies to the modal as intended, the modeled 666 × 374 viewport gives a roughly 337 × 268 board. The 28-unit close control becomes about 17.5 units and the 30-unit tabs about 18.7 units high. Without scaling, a centered 430-unit frame extends 28 units beyond the top and bottom of that viewport. These estimates omit insets and do not establish actual rendered sizes.

Check touch reach and safe areas first. Consider a compact layout with larger hit areas, a scrollable body and a close control that stays reachable. Measure the rendered controls after scaling. Test desktop, landscape phones and the actual device safe areas. The project’s 44 × 44 touch target is a design target for this review.

The source uses different colors for active tabs and truncates the right column of stat rows. Test selected-tab recognition without color and long names in both columns. Consider a persistent selected marker and a detail view for values that cannot fit. Ask players to find their rank and explain the difference between personal, server and global records.

Before responses arrive, missing state can display default ranks, zero values or empty standings. Check whether these can be mistaken for confirmed data. Consider distinct loading, unavailable and genuinely empty states, with retry where appropriate. Test delayed and failed responses and switching tabs while a request is pending.

The recap can become visible when a season-state event is received, independently of opening the board. Check whether it overlaps other dialogs or interrupts play. The Continue handler hides the recap before sending the acknowledgment. Verify behavior after a delayed or rejected acknowledgment and on rejoin. The client source alone cannot establish server persistence.

The source uses click handlers and an Escape handler. Check controller selection, activation and focus return with the board open, and test closing by moving away from the anchor. Confirm behavior when another modal is already open.

## Practice and verification

### Desktop Studio observation

At a 1524 × 764 viewport, the runtime modal reported a 540 × 430 absolute size. The existing modal was made visible in the client for inspection, bypassing the normal world prompt. Clicking Server Board and Season Rank changed the visible content and selected-tab styling. The season view showed the Month Thresholds value ending in an ellipsis. The source sets right-column text to truncate at the end. Check whether players need the omitted thresholds and offer a readable expanded view if so.

The console reported memory-only persistence. The session did not verify a rollover, acknowledgment persistence, controller navigation or phone layout. Play was stopped without saving the place.

### Threshold text measurement

A later desktop Play Solo check found `TextFits=false` on the visible threshold value. The label was about 262 × 38 units, with wrapping off and end truncation enabled. The title fit. In temporary labels at width 261 and the same font and size, wrapping the abbreviated text fit at height 38 and reported 24 units of text height. It failed at height 20.

The expanded wording needed 48 units of text height in a 100-unit label. It failed at height 38. See the [recorded measurements](../../../assets/ui_ux_study/research/record-threshold-text-measurements.json). The temporary labels were removed when Play stopped.

Wrapping the abbreviated string could expose more of it at this width. The abbreviations still need comprehension testing. A disclosure with separate full-name rows gives each threshold more room. Test long translations and scaled layouts before selecting a row height.

### Design iteration

The [standalone record board study](../../../assets/ui_ux_study/record-board-study.html) explores an expandable list of rank thresholds, wrapping rows and explicit loading, empty and failed-refresh states. Its sample values are fictional. Open Season rank and expand Monthly rank thresholds. Use Simulation controls to compare a failed refresh with an initial failure.

The prototype keeps the last successful results visible during refresh and labels them as previous results when refresh fails. It ignores superseded responses. Test the disclosure and row wrapping at narrow widths, with keyboard navigation and with relevant players. The prototype has not been verified in the game.

The prototype also offers top navigation, a fixed sidebar and an adaptive layout in Simulation controls. Compare available space for record values as the window narrows. The adaptive breakpoint is an illustrative design choice. The selected board is preserved when the layout changes.

![Illustrative record board layout comparison](../../../assets/ui_ux_study/research/record-board-sheet.png)

The [layout comparison](../../../assets/ui_ux_study/research/record-board-sheet.svg) shows a simplified version of the observed truncation, an expanded disclosure and a compact proposal. The drawings use equal scale and fictional values. The compact version stacks labels and values, increasing the space needed to see all rows. Check that scrolling reveals the remaining content and that the disclosure can be closed easily.

Regenerate the sheet with `node assets/ui_ux_study/research/record-board-sheet.cjs`. On Windows, run `& ./assets/ui_ux_study/research/render-record-board-sheet.ps1` for the PNG preview.

### Further checks

Run `node assets/ui_ux_study/research/record-board-layout.cjs` to compare scaled and unscaled assumptions. Its tests check the source declarations and arithmetic. In Studio, capture the actual board and recap, measure visible bounds and record input routes. Ask relevant players to explain each scope and locate their own progress. Record observations separately from hypotheses.

Prioritize unreachable controls and blocked input if observed. Then address ambiguous data states and truncated values. Recheck each affected state after a proposed change.

The [usability study protocol](Record%20Board%20Usability%20Study.md) supplies neutral tasks, completion criteria and a scoring exercise for the prototype. Its example observations are fictional.
