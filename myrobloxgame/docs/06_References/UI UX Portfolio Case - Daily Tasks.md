# UI/UX Portfolio Case · Daily Tasks

This case applies the [portfolio assessment](UI%20UX%20Portfolio%20Assessment.md) to the [Daily Tasks review](Daily%20Tasks%20UI%20Design%20Review.md) and [responsive prototype](../../../assets/ui_ux_study/task-panel.html). The prototype uses fictional rewards. No player study has been conducted.

## Problem and evidence

Players need to find daily and weekly goals, understand progress and claim available rewards. Studio measurements showed a 28 × 28 Close control on the desktop viewport and approximately 17–18 × 17–18 on two phone presets. The task buttons measured approximately 19 units tall on those presets while showing In Progress. These measurements establish rendered dimensions in the sampled sessions. They do not establish error rates or physical comfort.

The source shows daily completion in the HUD count and daily plus weekly claim availability in the notification dot. A weekly-only reward may therefore be difficult to interpret. This remains a hypothesis.

## Decision record

| Option | Benefit | Tradeoff |
| --- | --- | --- |
| Retain uniform scaling | Preserves the existing arrangement | Text and controls shrink with the panel |
| Reflow the panel and scroll the list | Preserves room for labels and controls | Some tasks may be below the fold |
| Split each task into a detail screen | Gives each action more space | Adds navigation to compare tasks |

The prototype explores reflow with a scrollable list, visible period selection and a persistent claim action. It keeps progress and feedback visible in the task context. Its 44 CSS pixel minimum is a web study choice. Measure Roblox hit regions on the target devices before deciding on game dimensions.

The simulated claim uses a captured period and generation. Duplicate submissions are ignored while pending. A rejected request leaves rewards available. A reset invalidates an older request. The lost-response exercise commits the claim in the simulated authority while leaving the display uncertain. Check claim status to reconcile before making another claim. Production integration would require an authoritative server response and a reliable way to look up the outcome of the specific request.

## Assessment

| Criterion | Level | Evidence and limit |
| --- | --- | --- |
| Research | 1 | The review defines questions and tasks. No participant observations are available. |
| Information structure | 2 | The prototype separates Daily and Weekly and labels the scope. Findability remains untested. |
| Visual design | 1 | The CSS specifies wrapping and scrolling. The prototype has not been visually verified at target sizes. |
| Interaction | 2 | The model and adapter tests cover pending, rejection and switching periods. They use simulated responses. |
| Accessibility | 1 | The markup specifies labels, status and focus return. Real keyboard and assistive-technology sessions remain open. |
| Content | 1 | The prototype uses explicit claim and progress labels. Comprehension needs observation. |
| Measurement | 2 | Studio supplied actual bounds for the existing panel. No performance or preference comparison has been measured. |
| Delivery | 1 | The prototype is separate from the game. Server integration and acceptance testing remain open. |

These levels reflect the available evidence for each criterion. They do not establish proficiency across the full design discipline.

## Evaluation plan

1. Recruit players with relevant experience and input needs. Explain the session, obtain consent and provide a way to stop.
2. Give a neutral task such as “Find the reward available this week and claim it.” Avoid naming the tab or button.
3. Record first action, independent completion, assistance, mistaken claims and recovery. Record device, input method and any missing outcome.
4. Compare the existing panel with the proposed design under comparable conditions. Counterbalance order when participants try both. Include a delayed response and a rejected claim.
5. Ask what the HUD indicator means. Test long titles, safe areas and controller focus on the intended platform.
6. Revisit the decision with observations. Keep individual failures and unresolved risks visible alongside aggregate results.

## Revision record

The initial source review raised a question about scaling. Studio measurements confirmed shrinking on the sampled presets. The proposed revision preserves larger web controls and allows scrolling. Whether this improves play remains open until the Roblox version and participant tasks are tested.
