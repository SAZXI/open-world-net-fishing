# Perceived performance and loading states practice

An interface can acknowledge input promptly while a task takes time to finish. Measure both. A quick animation can make input feel responsive while the underlying operation remains unresolved.

## Choose feedback from the known state

| State | Useful feedback | Risk to avoid |
| --- | --- | --- |
| Short request | Acknowledge the action and show the result when ready. | A flashing spinner can distract from a fast result. |
| Longer request | Show a loading state in the affected area and keep navigation available. | A blank page gives no indication that work is underway. |
| Measurable work | Show progress based on a meaningful completed amount. | A fabricated percentage can mislead people about remaining time. |
| Refresh with previous data | Keep the previous result when safe and label its age or refresh status. | Old information can appear current. |
| Failure or timeout | Explain the known failure or uncertain outcome and offer a safe recovery route. | Repeating a consequential write can create duplicates. |

## Worked example

A fish collection screen loads a player's records. The following timings are fictional. A fast response takes 80 ms, a slower one 900 ms and a disrupted one 4,500 ms.

For practice, show a loading indicator after 300 ms if the request remains pending. The fast request finishes before the indicator appears. The other requests show feedback while waiting. The delay is a design hypothesis to test, and the right value depends on the task and platform.

When refreshing, keep the previous records visible with their last-updated time if they remain safe to display. When switching collections, associate each response with its request and collection. A late response must not replace the currently selected collection. Offer retry after a failed read. A failed write may have an unknown outcome and needs reconciliation before another write.

## Evaluate the experience

Record input-to-feedback time, time to usable content, task completion and recovery separately. Test fast, slow, failed and out-of-order responses. Check that focus stays on the selected control and meaningful status changes are announced without repeated interruptions.

For web interfaces, [Interaction to Next Paint](https://web.dev/articles/inp) describes responsiveness across interactions. [Core Web Vitals](https://web.dev/articles/vitals) also includes loading and layout stability measures. These measures describe aspects of page experience. They do not establish task success or Roblox performance.

## Practice

Use the [timing simulator](../../../assets/ui_ux_study/loading-study.html) to advance a virtual clock and inspect the request log. Start a second read before the first completes to see how the current selection is protected.

Compare text and a static skeleton during a first load. Both retain the same status message. The skeleton is decorative and disappears when content arrives. A refresh keeps the previous record visible.

The simulator keeps visible feedback separate from its live region. It skips announcing the brief pending phase and updates the live region for loading, completion or failure. Check actual announcement timing with a screen reader before using this pattern in production.

1. Compare an empty panel, a skeleton and a labeled loading state at the same response times.
2. Ask participants what they believe is happening and whether they can leave safely.
3. Record mistaken repeat actions and whether previous data was understood to be stale.
4. Revisit the indicator delay and layout once actual timing and observation data are available.
