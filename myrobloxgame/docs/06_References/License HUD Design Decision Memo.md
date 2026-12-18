# License HUD design decision memo

## Decision to investigate

Evaluate the two-line pill first. It keeps the current rank visible alongside level and XP. The compact pill reserves less vertical space and exposes rank in the details panel. Use the compact option if the extra row interferes with gameplay or neighboring HUDs and players can still find rank information reliably. This is a provisional design choice for testing.

## Evidence and limits

The [responsive review](License%20HUD%20Responsive%20Design%20Review.md) records one desktop Studio session at 1524×764. The rank and XP label rectangles overlap in source, while the default rendered text did not visibly collide. The session showed small secondary text in the popover. It did not establish phone usability, controller focus or player understanding.

The [web prototype](../../../assets/ui_ux_study/license-study.html) demonstrates both arrangements and a reset review. Its model and adapter tests cover the simulated confirmation and focus calls. Roblox rendering and account behavior require separate checks.

## Tradeoffs

| Option | Advantage | Risk |
| --- | --- | --- |
| Two lines | Rank remains visible without opening the panel. | More vertical space may obstruct nearby HUD elements. Long names can grow the pill. |
| Compact | Smaller footprint and less competition with the game scene. | Rank requires opening the panel. Players may miss the detail or misinterpret the pill as passive status. |

The [rendered typography comparison](../../../assets/ui_ux_study/research/license-type-study.png) shows a long rank needing an additional line in the expanded option. Include that height in the HUD clearance check. The drawing uses a substitute font and does not measure Roblox text bounds.

Both options need a clear way to open and close details. Both need the reset consequences visible before confirmation. A separate confirmation step takes longer, so check whether it prevents mistakes without making cancellation difficult.

## Formative study plan

Recruit players with varied familiarity and relevant input and access needs. Begin with a small moderated round and record the actual sample and devices. Obtain consent, explain recording and withdrawal, and avoid collecting account identifiers. Include phone and controller sessions where available. Record missing device coverage.

Assign the first layout in balanced order across participants. Use comparable fictional scenarios and rotate task order where practical. Record first-exposure findings separately because later attempts may benefit from learning. Use the same task wording for each layout.

1. Ask the player to identify their current rank and progress. Record the answer, whether they opened details, time and assistance.
2. Ask what rank comes next and where they would look. Record the route and any wrong turns.
3. Present an eligible rebirth scenario. Ask the player to explain what would reset, then cancel. Record comprehension, unintended confirmations and focus return.
4. Repeat with unmet requirements and long rank names. Check touch clearance, text clipping and controller reachability in Studio.

Define independent success as a correct answer or action without moderator help. Record assisted, failed and unobserved outcomes separately. Capture the actual viewport and input method with each observation. Keep notes about what happened separate from explanations of why.

## Decision and follow-up

Address unintended resets and inaccessible controls before comparing speed or preference. Favor the two-line option if rank retrieval is easier and its footprint leaves essential controls clear. Favor compact if the larger footprint causes obstruction and rank remains discoverable. If evidence conflicts across devices, test an adaptive layout and record the conditions for each variant.

Before release, check the selected layout in Roblox on the supported devices and inputs. Verify long labels, safe insets, confirmation cancellation and server-authoritative reset results. No participant study or production change has been completed for this decision.
