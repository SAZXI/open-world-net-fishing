# Market UI Design Review

Review on 17 December 2026. This review combines source inspection with a temporary desktop Play Solo session. No game scripts were changed and the place was not saved.

## Evidence and limits

- [Economy UI controller](../../../src/StarterPlayer/StarterPlayerScripts/Economy/EconomyUiController.luau) builds the market, inventory rows and sale controls.
- [Responsive HUD](../../../src/StarterPlayer/StarterPlayerScripts/ResponsiveHud.client.luau) calculates a viewport scale and applies a UIScale to named ScreenGuis.
- [Economy service](../../../src/ServerScriptService/Economy/EconomyService.luau) validates sale requests and sends a completion event when fish are sold.
- [Roblox ScreenGui reference](https://create.roblox.com/docs/reference/engine/classes/ScreenGui) describes inset and display-order behavior. [Roblox UI guide](https://create.roblox.com/docs/ui) describes containers, objects and layouts.

Source estimates cannot establish rendered size or overlap. The desktop Play Solo observations below cover one session. Mobile reach and controller behavior remain unverified.

## Studio viewport check

The earlier Edit viewport showed a net-design gallery with labels on the display surfaces. The market was absent from that view.

The gallery illustrates a spatial-label design question. In the captured perspective, nearby labels were easier to distinguish than labels in the distant rows. The distant text was foreshortened against the scene. This observation applies to the current editor camera, not a player's viewing distance or a measured contrast ratio.

For a future gallery review, check labels at intended viewing distances and angles. Compare a closer label, a camera-facing label and a selectable list of names. Check whether each option preserves the association between name and net.

### Desktop Play Solo

The place reported GameId 0 and the console reported memory-only persistence. The session opened the Sunny Island buyer, caught three fish and selected one row. Studio returned to Edit mode without saving.

- The populated market displayed names, values and individual Sell buttons. Selecting a row changed its background and the Sell Selected count and total. The row had no explicit checkmark.
- Client bounds measured 436 × 396 for the modal and 48 × 26 for each individual Sell button. These are the observed desktop GUI bounds.
- A story unlock banner appeared behind the modal. Its bounds were (577, 536) to (947, 594), while the modal extended to y = 551. The modal's higher display order covered the banner's top 15 units. The screenshot showed the banner partly obscured below the modal.
- The session did not submit a sale or verify a rejected request. It did not test mobile layouts or controller focus.

### Focus during list refresh

In a separate desktop Play Solo session, the test assigned a fish row to `GuiService.SelectedObject` and activated a row with a mouse click. After the list refreshed, the selected object was named `FishRow_2`, had no parent and was no longer a descendant of the market modal. The Sell Selected label had updated to one fish.

This establishes that the test left a detached selected object after a refresh. The Studio client reported `GamepadEnabled = false` and keyboard/mouse as its preferred input. A simulated D-pad press did not establish gamepad navigation. Physical controller activation, focus movement and visual focus remain unverified.

To investigate a fix, preserve the focused fish's UID before rebuilding rows, then assign focus to its new row if it still exists. Define a nearby-row or footer fallback when it disappears. Test both selection and inventory updates with a controller, including closing the modal.

The [standalone market mockup](../../../assets/ui_ux_study/market-redesign.html) keeps the same checkbox when selection changes. After a simulated sale, it returns focus to a retained selection or nearby row when the user has stayed on the status message. It leaves focus alone if the user moved elsewhere or closed the market. Adapter tests cover these paths. Native browser focus and Roblox controller behavior still need verification.

### Compact phone simulation

Studio's iPhone 7 preset ran in landscape with a client viewport of 666 × 374. The place's ScreenOrientation was Sensor. The simulator preset reported 667 × 375 before orientation and viewport adjustments.

With a populated bag, the client reported a modal size of 271.77 × 246.84 and individual Sell buttons of 29.92 × 16.21. The close button measured 17.45 × 17.45. Sell Selected measured 119.68 × 23.69. These measurements agree with the uniform-scale estimates and fall below the project's 44 × 44 touch guidance in at least one dimension.

The screenshot showed the modal and three or more fish rows over the game scene. The client reported a TextBounds height of 6 for a sample metadata label and 9 for the title. These values describe the simulated rendering. Physical readability and touch accuracy require device testing.

The simulator returned to its default device after Play stopped. The readable graphics and quality settings matched their starting values. The simulator masked memory settings, so their values could not be independently compared. No place save was performed.

## Findings

| Area | Source evidence | Design implication and verification |
| --- | --- | --- |
| Touch targets | The individual Sell button is 48 by 26 offsets at lines 400–415. Market tabs use 28-pixel heights at lines 1608 onward. The workspace mobile UI QA guidance specifies 44 by 44 rendered pixels for interactive buttons. | These dimensions suggest a target-size risk. Measure each button's AbsoluteSize and actual hit region on compact phones. Check nearby controls and thumb reach before choosing changes. |
| Scaling | The scaler uses the smaller of viewport width / 1020 and height / 600, clamped to 0.55–1. At 666 by 374 its calculated factor is about 0.623. | If applied to the button offsets as expected, the 48 by 26 button would be about 30 by 16 pixels. Confirm actual layout in Studio. Scaling can reduce text and targets as well as the modal. |
| Insets | EconomyHUD sets IgnoreGuiInset to false at line 1484. The reviewed UI controllers do not explicitly set ScreenInsets. Roblox documents false as CoreUISafeInsets. The workspace QA skill asks for DeviceSafeInsets. | Check the intended relationship to Roblox's top bar and device cutouts. Verify actual inset values and safe regions before changing the setting. |
| Selection | refreshSellTab destroys and recreates row buttons at lines 336–350 and 423–430. Selection is represented by a different row background and stroke. | Check whether controller focus survives refresh and whether selection is recognizable without color. Consider a visible checkmark or selected label if testing confirms a gap. |
| Sale feedback | Sell Selected clears the local selection immediately after sending at lines 1728–1734. The server can return early on a debounce or distance check and sends SellCompleted only for a positive sale at lines 627–665. | A rejected request could leave the player uncertain about the outcome. Trace the full client state and test rejection before proposing a pending or rejection message. Any new remote or payload needs the project contract documentation. |
| Layering | Economy, boat and fish book ScreenGuis each use DisplayOrder 15. StoryHUD uses 2. | Check whether multiple modals can be open together and whether notifications obstruct actions. Equal display orders alone do not prove an overlap. |

## Sale recovery trace

The current [client handler](../../../src/StarterPlayer/StarterPlayerScripts/Economy/EconomyUiController.luau#L1726) sends selected IDs and clears the local selection. The handler does not call `refreshSellTab` immediately after clearing it. The rendered row styling can therefore remain until a later refresh.

The [server handler](../../../src/ServerScriptService/Economy/EconomyService.luau#L632) returns early when the action debounce or buyer-distance check fails. It sends `SellCompleted` only when at least one fish sells. The [client listener](../../../src/StarterPlayer/StarterPlayerScripts/Economy/EconomyUiController.luau#L1913) displays a success toast. The reviewed sale path has no corresponding rejection event.

This establishes a possible feedback gap from source. It does not establish what players see after other inventory updates or whether they encounter the distance check in practice.

### Proposed recovery experiment

1. Record the selected fish and displayed total before sending.
2. Show a pending state while waiting for the server. Keep the selection available for recovery.
3. Return a validated result with a clear reason when the server rejects the sale. For a distance rejection, explain how to return to the buyer.
4. Clear the selection after confirmed success and show the receipt. If the result is unknown, reconcile before allowing a new sale.
5. Compare the existing and proposed flows with the same tasks. Record whether players identify the outcome, recover without help and avoid repeated submissions.

Any change to remote schemas requires updating the RemoteEvent Contracts note. This experiment is a proposal. No game scripts were changed.

## Color contrast calculation

The [market controller](../../../src/StarterPlayer/StarterPlayerScripts/Economy/EconomyUiController.luau) sets white text on gold `Color3.fromRGB(214, 154, 48)` for Sell and Sell All. The enabled Sell Selected button uses white text on `Color3.fromRGB(40, 148, 102)`.

Using the [contrast exercise](../../../assets/ui_ux_study/color-model.js), the opaque sRGB color pairs give the following ratios.

| Pair | Ratio | Design implication |
| --- | --- | --- |
| White on gold | 2.464:1 | Below the WCAG normal-text 4.5:1 and large-text 3:1 thresholds |
| White on green | 3.806:1 | Below the normal-text threshold |
| Proposed dark text `#102432` on gold | 6.456:1 | Meets the normal-text reference threshold |
| Proposed white on darker green `#176B4A` | 6.485:1 | Meets the normal-text reference threshold |

WCAG defines web content requirements. These values provide a design reference for the game. The calculation assumes opaque, unmodified colors. Inspect actual rendering, text size, hover and pressed states, transparency and scene backgrounds before selecting a palette.

Reproduce a pair from the workspace root with `node -e "console.log(require('./assets/ui_ux_study/color-model.js').contrast('#ffffff','#d69a30'))"`.

## Layout constraint estimates

With Sell active and tabs visible, the source defines a 436 × 396 modal, a title at (18, 14) sized 142 × 24, and a tab frame at (148, 12) sized 196 × 28 in modal coordinates. The title and tab rectangles intersect by 12 × 24 units. This does not prove the visible title overlaps a tab. The current title may fit within the nonintersecting area, while longer titles need a rendered check. Other market modes can hide the tabs or resize the modal.

The list ends at y = 332 and the footer buttons begin at y = 344 in the same coordinate system. The source leaves a 12-unit gap. The two footer buttons have a 50-unit horizontal gap.

If the viewport scale applies uniformly as intended, a 666 × 374 viewport gives a scale of about 0.6233. The modal would be about 271.8 × 246.8 and the individual Sell button about 29.9 × 16.2. The close button would be about 17.5 × 17.5. These estimates fall below the project's 44 × 44 rendered touch target guidance.

Run `node assets/ui_ux_study/market-layout.cjs` for the estimates at several sizes. The [geometry script](../../../assets/ui_ux_study/market-layout.cjs) uses manually transcribed source dimensions and a uniform scale assumption. It does not measure engine hit regions, safe insets, text bounds or actual viewport behavior.

### Layout alternatives to test

Reserve separate header space for the title, tabs and close action. On compact screens, consider placing tabs in a second row and increasing target height. At scale 0.6233, a 44-pixel target would require about 71 source units if uniformly scaled. Recalculate list height and footer position after any change. Verify that the resulting list can scroll and the close and sale actions remain reachable.

## Button activation across input methods

The current market controller connects the Sell, Sell Selected, Sell All and tab buttons through `MouseButton1Click`. Roblox's [GuiButton reference](https://create.roblox.com/docs/reference/engine/classes/GuiButton) explicitly describes `Activated` for mouse, touch and selected gamepad buttons. Its `MouseButton1Click` description covers a complete left click. Review the intended input paths before changing event connections.

For a proposed cross-input revision, connect each action once through `Activated` and keep the same action handler behind it. Selection focus and button eligibility still need separate work. The source rebuilds fish rows after selection, so test where focus lands when a row is replaced. Avoid connecting both events to the same action without checking for duplicate submissions.

Use the same task with mouse, touch and a selected gamepad control. Check that one activation changes the intended selection or sends one sale request, that a disabled action does nothing, and that closing returns focus to a useful control. Test press and release outside the target where applicable. This is a proposed verification plan. The source inspection does not establish gamepad behavior.

## Review tasks

1. On a compact landscape phone, select one fish, sell it and return to fishing. Measure rendered button bounds and check nearby Roblox controls.
2. Attempt a sale after leaving the buyer's range. Observe the actual feedback and whether the player can recover.
3. Navigate the market using a controller. Select a row, inspect the focus after the list refreshes, and close the modal.
4. Open relevant interfaces and trigger a story notification. Inspect visual and input priority, including close and sale actions.
5. Record screenshots, device and input context, actual outcomes and any assistance. Compare the observed issues with the risks above.

The desktop session covered opening the market, selecting a row and observing a banner overlap. The compact simulation measured bounds with a populated bag. The remaining tasks need further testing on the relevant devices and input methods.
