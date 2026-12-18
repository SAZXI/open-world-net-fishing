# Daily Tasks UX Case Study

## Context

The [Daily Tasks controller](../../../src/StarterPlayer/StarterPlayerScripts/Economy/DailyTasksUiController.luau) displays daily completion on the HUD pill. Its notification dot represents claimable rewards across daily and weekly tasks. The modal has separate period tabs and a reset countdown. The [inventory service](../../../src/ServerScriptService/Economy/PlayerInventoryService.luau) validates and awards claims for each period.

## Design question

Suppose daily progress is 2/3 and weekly rewards are ready. The pill can show 2/3 with a dot. A player might expect a daily reward after opening it. This is a hypothesis about interpretation. The source establishes the differing scopes, and a playtest is needed to learn whether they cause confusion.

## Compare alternatives

| Option | Benefit to investigate | Trade-off |
| --- | --- | --- |
| Label both periods and their ready counts | Makes the dot’s meaning explicit | Requires more HUD space |
| Keep a compact pill and open the period with a ready reward | Can shorten the path to claiming | Automatic selection may surprise returning players |
| Keep the pill and add a period-specific message in the modal | Preserves the existing HUD footprint | Players may still misunderstand the dot before opening |

The [isolated practice](../../../assets/ui_ux_study/daily-practice.html) explores explicit labels and period-specific claims. Its fictional state includes a simulated failure and reset during a pending claim. It uses no Roblox data and does not implement the game’s network contract.

## Study and decision

Ask players what the HUD indicates before opening it, then ask them to collect a weekly reward and explain when tasks reset. Record their first action, interpretation, success and assistance. Compare the compact and expanded options at actual HUD sizes with touch and controller input. Check countdown comprehension after a reset and whether a failed claim remains recoverable.

Record any observed confusion separately from the source findings. Choose a design after reviewing evidence and available screen space. No live playtest or production change has been made.
