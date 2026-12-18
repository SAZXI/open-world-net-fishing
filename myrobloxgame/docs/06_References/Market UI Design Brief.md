# Market UI Design Brief

Practice proposal for Open-World Net Fishing. This brief develops the [static market review](Market%20UI%20Design%20Review.md). It has no approved implementation or measured player results.

## Task and evidence

The primary task is to sell chosen fish while keeping the rest. Secondary tasks are inspecting value, selling the entire bag and returning to fishing.

The current [market controller](../../../src/StarterPlayer/StarterPlayerScripts/Economy/EconomyUiController.luau) builds selectable rows, individual sale buttons and selected/all sale actions. It displays each fish's value and a selected total. The [viewport scaler](../../../src/StarterPlayer/StarterPlayerScripts/ResponsiveHud.client.luau) scales managed interfaces down to 0.55. The [economy service](../../../src/ServerScriptService/Economy/EconomyService.luau) validates sales and emits a completion event for a positive sale.

The static review raises questions about rendered target size, selection recognition and rejected requests. It provides no evidence of actual player difficulty. Validate these questions on the target devices.

## Layout alternatives

| Approach | Benefits to investigate | Risks to investigate |
| --- | --- | --- |
| A · Selectable list with fixed summary | Supports comparing names and values, and keeps the selected total near the action | Long lists require scrolling, and the fixed footer reduces space |
| B · Fish cards with individual actions | Provides space for fish art and an obvious individual sale action | Fewer items fit on screen, and adjacent sale controls may increase mistakes |

Start the next sketch with A because the primary task involves choosing several items. Compare both layouts with the same inventory and tasks before deciding.

![Conceptual market wireframes showing a list, cards and a compact list](../../../assets/ui_ux_study/market-wireframes.svg)

The wireframes illustrate grouping and relative emphasis. Their dimensions are not Roblox offsets or measured touch targets.

### Interactive comparison

The [responsive market mockup](../../../assets/ui_ux_study/market-redesign.html) explores the list approach in a browser. It separates the title and close action, wraps the footer actions on narrow screens and confirms Sell all. Try the rejection simulation and compare selection recovery with the original [market exercise](../../../assets/ui_ux_study/index.html).

The mockup covers the sell flow only. Its browser dimensions and native controls do not establish Roblox hit sizes, controller behavior or visual quality. Those require Studio and device testing.

### Compact layout geometry

The [reflow calculator](../../../assets/ui_ux_study/market-reflow.cjs) proposes a separate title row, tab row, scrolling inventory and footer. It uses 44 logical pixels as the minimum button size. It accepts safe-area insets and switches to stacked actions when space is limited.

At 666 × 374 with zero insets, the proposed panel is 520 × 350. The list receives 138 pixels of height, and the footer buttons are 244 × 44. The larger panel obscures more of the scene. At very short heights, the calculator allows the entire panel to scroll.

These are design coordinates. Run `node --test assets/ui_ux_study/market-reflow.test.cjs` to check geometry across sample viewport sizes.

### Temporary Studio preview

In the iPhone 7 landscape simulation, a temporary client-only preview used the calculator's geometry. Studio reported a 520 × 350 panel, a 496 × 138 list and a 44 × 44 close button. The screenshot showed separate header and tab rows, two complete fish rows and part of the next row.

The preview made the active tab as bright as the primary action. A revision used a bordered tab and reserved the bright fill for Sell selected. The first border attempt outlined the text. Setting the stroke to border mode corrected the appearance in the next capture.

The larger panel covered much of the scene. Touch controls remained visible at the lower edges behind the preview. A production modal needs a decision about gameplay input and touch controls while open. Verify this on devices and with controller navigation.

The preview existed only during Play Solo and was discarded on stopping. No place or game scripts were saved. The visual check did not establish task success, text scaling across locales or physical touch accuracy.

### Gameplay input while the market is open

The current net input controller ignores inputs marked as processed by Roblox and inputs during photo mode. Its keyboard handlers for Q, F and X have no explicit market-open check. F requests an auto-cast toggle, Q requests a challenge action and X can request cancellation during casting or soaking. Mouse and touch casting also depend on input processing and the aim target.

This source review identifies a possible conflict. It does not establish which inputs Roblox actually marks as processed while the market is visible. The preview showed touch controls behind the panel, but it did not test gameplay actions.

For a proposed modal, define which actions remain available while it is open. A shared interface state could suspend new casts and gameplay shortcuts, hide or disable overlapping touch controls, and restore the previous input and focus state on close. Decide separately whether an already active cast or auto-cast continues. Ensure closing one panel does not unblock gameplay while another remains open.

Verify in a disposable play session that Q, F, X, clicks and touches behave as specified while the market is open. Check the same inputs after closing it, and repeat with a cast already active. Observe server state as well as the HUD. Avoid enabling auto-cast in a live session for this test.

## Layout specification

1. Place the title, bag count and close action in the header. Keep the close action reachable when the list scrolls.
2. Put the fish name, weight, rarity and value in each row. Show a checkmark and a selected state for chosen rows. Preserve readable labels with long species names.
3. Place the selected count, sale total and primary Sell selected action together in the footer. Give Sell all a distinct label and review its consequence before committing.
4. Keep the list scrollable between header and footer. On compact landscape screens, reduce decorative space first. Allow vertical scrolling for content that cannot fit.
5. For keyboard and controller use, specify a focus order from close through the list to the footer. Preserve the focused fish by UID when rows refresh. Restore focus to a nearby row or the footer when that fish is sold.

### Size and visual checks

Use the safe viewport after platform insets. Measure actual rendered hit regions on each device. The project's mobile QA target is 44 by 44 rendered pixels for buttons. If a 0.55 scale applies uniformly, an 80-unit offset becomes 44 rendered pixels. This calculation is a starting estimate and needs Studio and device verification.

Use a strong primary action, readable secondary text and visible focus. Check contrast against actual surfaces. Pair selection color with a checkmark or text. Confirm that enlarged text and localized names do not obscure prices or controls.

## Interaction states

| State | Visible feedback | Behavior |
| --- | --- | --- |
| Empty bag | Explain that the bag is empty | Keep close available and disable sale actions |
| Nothing selected | Show zero selected and zero sale total | Allow row selection |
| Selected | Mark each selected row and show the total | Allow deselection and review |
| Pending | Show a selling message and retain the selection summary | Prevent duplicate requests while preserving a way to leave |
| Completed | Show the sold count, credited amount and updated bag | Reconcile with server state and restore sensible focus |
| Rejected or expired | Explain what is known and offer recovery | Preserve selection when still valid and allow retry after reconciliation |

The client cannot determine a sale outcome from a button press alone. A reliable rejection or timeout design needs a reviewed server response contract and reconciliation strategy. If a RemoteEvent or payload changes, update the project’s RemoteEvent Contracts document. Avoid treating a local timeout as proof that the server did not sell.

## Acceptance and study

- On compact touch devices, measure target bounds and check adjacent hit regions. Complete a selected sale without accidentally activating Sell all.
- With a controller, navigate the list, change selection, trigger a refresh and close the market. Record focus position and any unreachable action.
- With long names and a full bag, verify that the value and selection remain legible and the footer remains reachable.
- Exercise success, rejection and leaving the market during a pending request. Check the displayed result against authoritative inventory and currency.
- Ask participants to sell the smaller fish and keep the larger one. Record independent completion, mistaken sales, assistance and their explanation of the total. Compare layouts using the same task and report the device context.

These are proposed acceptance criteria. Studio, physical-device and participant testing remain outstanding.
