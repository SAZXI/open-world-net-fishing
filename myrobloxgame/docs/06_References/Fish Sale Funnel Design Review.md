# Fish Sale Funnel Design Review

This is a source review of the current fishing game. It describes code paths, not observed player behavior. No gameplay changes or telemetry were installed.

## Task and evidence

The task is to sell a chosen fish while keeping another. The player needs to distinguish selected sales from selling the whole bag, understand the proceeds and recover if a request fails.

| Step | Source evidence | Question to investigate |
| --- | --- | --- |
| Open the market | [EconomyUiController](../../../src/StarterPlayer/StarterPlayerScripts/Economy/EconomyUiController.luau) opens the market and clears the selection. | Can players find the sell view at the buyer? |
| Select | The same controller tracks selected UIDs and displays the selected count and value on Sell Selected. | Can players tell which fish are selected without relying on color? |
| Submit | The selected and all buttons send different modes through SellFish and immediately clear the local selection. | If the request is rejected, can players reconstruct their intent? |
| Validate | [EconomyService](../../../src/ServerScriptService/Economy/EconomyService.luau) checks payload, debounce and proximity. Several branches return without sending SellCompleted. | What does the player understand when no receipt arrives? |
| Confirm | [PlayerInventoryService](../../../src/ServerScriptService/Economy/PlayerInventoryService.luau) applies a valid sale and emits state. The service sends SellCompleted when soldCount is positive. [EconomyStateStore](../../../src/StarterPlayer/StarterPlayerScripts/Economy/EconomyStateStore.luau) forwards the receipt to listeners and the UI shows a toast. | Can players explain the result and distinguish it from a pending request? |

## Measurement plan

For a moderated study, give two distinguishable fish and ask the participant to sell one and keep the other. Observe selection, submission, receipt interpretation and recovery. Check the final inventory and record assistance separately. Include a controlled failed-request scenario in a test environment.

For a proposed instrumented study, define an eligible attempt when a participant begins the task. Count submissions and confirmed server sales separately. The current request and receipt paths do not provide a shared attempt identifier or a receipt for every rejection. They cannot alone establish an end-to-end funnel. A missing receipt could reflect a rejected request, delay or a lost observation.

If instrumentation is approved, specify a short-lived correlation token, server-side outcome categories and a timeout policy. Treat timeout as unknown until reconciled. Keep retries related to the original task and distinguish deliberate cancellation. Validate client observations against authoritative server outcomes. Review retention, access and privacy before collecting any data.

## Design decision to test

Try preserving the selection until a confirmed result, with visible pending and recovery states. Prevent duplicate submissions while the outcome is unknown. For Sell All, test whether a clear summary or confirmation helps people understand its scope. The source review suggests these questions; it does not establish the frequency or severity of actual mistakes.

Use the [funnel exercise](../../../assets/ui_ux_study/research/funnel.cjs) to compare confirmed success per enrolled attempt with success per observed submission. The exercise uses fictional traces and does not measure the game.
