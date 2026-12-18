# World Status HUD UI Review

## Evidence

The [HUD controller](../../../src/StarterPlayer/StarterPlayerScripts/World/WorldStatusUiController.luau) presents time, weather and tide in a pill and more detail in a popover. In a desktop Play Solo session, the pill displayed “Day • Clear • High Tide.” Clicking it opened a dark panel with the time, weather, tide, event and modifiers. The visible text was small relative to the scene, especially the modifier line. The live pill measured 216 × 36 and the panel 272 × 166 in client coordinates. The controller and live dimensions agreed for this state.

The console reported memory-only persistence and no other messages in the returned output. Studio was returned to Edit mode without saving the place. The event warning and active states were not observed in this session.

## Review questions

| Evidence | Interpretation and next test |
| --- | --- |
| The pill truncates at the end. Its active-event text puts the event and countdown before the time phase. | At compact widths or with longer names, some context may disappear. Inspect all event labels and ask players which information they can identify. |
| The popover has fixed dimensions and a wrapped 11-unit modifier label. | Long combined modifiers may exceed the available height. Test the longest actual combinations and enlarged text, then inspect clipping and reading comfort. |
| The pill toggles the panel and an unprocessed Escape closes it. No outside-click handler appears in this controller. | Test dismissal with other panels open and with controller input. Consider a visible close affordance if players cannot find the return path. |
| Event notices are displayed for five seconds, with automatically sized horizontal text and no explicit maximum width. | Test long active summaries on narrow screens and while another modal is open. Check whether important information remains available after the notice disappears. |

## Compact viewport measurements

The [viewport scaler](../../../src/StarterPlayer/StarterPlayerScripts/ResponsiveHud.client.luau) includes WorldStatusHUD and uses the smaller of width/1020 and height/600, clamped to 0.55–1. In Studio's iPhone 17 Pro simulation, a 750 × 381 resolution override produced a 625 × 360 camera viewport, a 0.600 scale and a 129.6 × 21.6 pill. The iPhone 7 with a 666 × 374 override produced a 665 × 373 viewport, a 0.622 scale and a 134.28 × 22.38 pill. These are client-coordinate measurements. The requested simulator resolution and camera viewport can differ.

Both measured heights fall below the [mobile QA guidance](../../../.agents/skills/mobile-ui-qa/SKILL.md) project threshold of 44 rendered units. The pill was visible in both captures. A simulated mouse click on the touch-enabled first viewport did not open the popover, so mobile dismissal and popover readability remain unverified. Test real touch activation, safe insets and physical-device readability before deciding on a layout change. Studio was returned to Edit with the original default device and matching observed rendering and performance settings.

## Design exercise

Compare the current pill with a version that preserves the short event name and exposes the remaining details on demand. Ask players what is happening, how long it lasts and where to find modifiers. Record independent answers, misreadings, device and input method. Check that the larger target and any notice leave nearby controls and the fishing scene usable. Treat the proposed layout as a hypothesis until tested.

![Three compact HUD layout concepts](../../../assets/ui_ux_study/research/world-status-sheet.png)

The middle concept keeps day, weather and tide visible in the calm state, with a short event name and countdown during an event. It uses 188 × 44 client units. The right concept uses 88 × 44 units and requires opening the panel to learn the weather or tide. Both leave more vertical space occupied than the current pill. The neighboring level pill also needs a touch-size review.

Prefer the middle concept for the next comparison if players often check conditions while fishing. Test the shorter concept when horizontal space is constrained. The drawing is illustrative and does not verify Roblox font metrics, clipping, safe insets or input. Recheck long event names and simultaneous HUD elements in the running game.

Regenerate the sheet with `node assets/ui_ux_study/research/world-status-sheet.cjs` and `& assets/ui_ux_study/research/render-world-status-sheet.ps1` in PowerShell. Run `node --test assets/ui_ux_study/research/world-status-sheet.test.cjs` for the drawing checks.

The [interactive study](../../../assets/ui_ux_study/world-status-study.html) lets you compare layouts, replay notices, change event phases and enlarge text. Open the panel while a notice is visible. The current layout can overlap the panel in the estimated geometry. The proposals suppress the notice while details are open. Notice width and placement are illustrative, so verify real overlap in Studio. Run `node --test assets/ui_ux_study/world-status-study.test.cjs assets/ui_ux_study/world-status-study-ui.test.cjs` for the model and interface adapter checks.

### Browser review

Chrome rendered the current-layout notice over the panel in the simulated active state. Enlarging text also truncated the current pill. The initial study clipped the panel’s Close button at the scene boundary. The revised study grows proposed pills with enlarged text and allows the panel to scroll. In Chrome, the enlarged active-event panel scrolled to a visible Close button, and clicking it dismissed the panel. The two-line proposal kept its two labels visible in the tested calm state. These observations apply to the browser study, which uses illustrative geometry.

The [WAI disclosure pattern](https://www.w3.org/WAI/ARIA/apg/patterns/disclosure/) specifies Enter and Space activation and an `aria-expanded` state matching visibility. In Chrome, Space collapsed the study’s panel, Enter expanded it, Tab reached Close, and Escape closed the panel and returned the visible focus outline to the pill. The study keeps the button’s accessible name stable during the countdown and announces phase changes through a status region. Screen-reader announcement behavior remains untested.
