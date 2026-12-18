# UX Product Discovery and Prioritization

## Frame the decision

Product discovery asks which user problem is worth solving and which assumptions need testing. For this exercise, the decision is what to investigate next in the Drift Isles market. The desired outcome is that players can sell the intended fish and return to fishing with confidence.

The [market review](Market%20UI%20Design%20Review.md) reports a desktop banner overlap and compact simulated button measurements. It also identifies a possible silent rejection from source inspection. The [design brief](Market%20UI%20Design%20Brief.md) describes a temporary compact preview. These records support investigation. They do not establish the frequency of mistakes on physical devices.

## Map opportunities

| User need | Evidence and uncertainty | Possible response |
| --- | --- | --- |
| Reach the intended control | Compact simulation measured small targets. Physical touch accuracy remains unknown. | Reflow controls, test larger targets and check scene obstruction. |
| Know which fish will be sold | Source shows selected totals and row styling. Recognition and error rates remain unknown. | Add a visible selection indicator or improve the review summary. |
| Know whether a sale happened | Source review identifies an early-return path worth tracing. Player experience on rejection remains unknown. | Test rejection feedback and define a recoverable outcome. |
| Read feedback while acting | The review reports a banner overlap in a desktop session. Its frequency remains unknown. | Review notification placement and modal priority. |

An opportunity is a user need or difficulty. A proposed response is one way to address it. Keep multiple responses open until the evidence supports a choice.

## Choose an investigation

1. Check for irreversible mistakes or accessibility barriers first. If a sale can occur without informed selection, investigate that risk promptly even without prevalence estimates.
2. Reproduce the suspected rejection with a controlled test and inspect the resulting UI. In parallel, measure the compact controls on a physical device if available.
3. Compare a reflowed list and a card layout with the same inventory and neutral tasks. Observe correct selection, recovery, assistance and scene visibility.
4. Revisit the order after results. Record which assumptions changed and which contexts remain untested.

The order above is a practice recommendation based on potential impact and evidence gaps. It is not an approved roadmap. Actual effort, device access and severity may change the order.

## Make tradeoffs explicit

For each candidate, record the expected benefit, evidence strength, implementation effort, dependencies and potential harm. Use ranges or qualitative estimates when precise figures are unavailable. Identify who supplied estimates and when they should be revisited.

For example, increasing target size may improve touch selection while reducing visible inventory. A smaller scrolling list can hide context. Test both the sale task and return to fishing. If the design changes remote contracts, follow the workspace documentation and server-validation rules.

## Practice

Choose one opportunity and write a hypothesis in the form “For [people in context], changing [interaction] may improve [observable outcome] because [evidence or assumption].” Define a counterexample and a guardrail. Write the smallest study that could change your decision. Explain what evidence would make you keep, revise or abandon the proposal.

An opportunity map supports discussion and prioritization. It does not prove user demand, business impact or causal effects.

## Worked discovery decision

**Decision** · Choose which market improvement to investigate before committing to a full redesign.

**Job story** · When my bag contains fish I want to keep, I want to sell only the ones I intend to sell, so I can earn coins without losing my collection. This is a proposed description of the situation. Ask players when they actually keep fish and what they consider valuable.

The [market review](Market%20UI%20Design%20Review.md) observed a selected row changing background and a count and value on the action. The [sale funnel review](Fish%20Sale%20Funnel%20Design%20Review.md) found that the client clears selection after sending and some server paths return without a completion receipt. These observations support two separate questions.

| Opportunity | Assumption to test | Candidate response |
| --- | --- | --- |
| Recognize the intended sale | Players can distinguish selected fish and understand the action’s scope. | Add a checkmark and selected count, or show an itemized review before selling. |
| Recover from rejection | Players notice a failed request and can reconstruct the selection. | Preserve the selection and provide a reason and retry route. |
| Reach controls on a phone | Players can activate the intended row and action in the available space. | Reflow the list and footer, or offer a separate review step. |

## Choose the next test

Start with the rejection path because an unresolved sale can leave players uncertain about their inventory. Reproduce the path in a disposable test environment and observe the receipt and final inventory. Then ask participants to sell one fish while keeping another. Introduce a controlled rejection and observe whether they can recover without help. Keep the original selection visible in one proposed layout and compare it with the current behavior.

Record intended and actual fish sold, independent recovery, assistance and time. Check for unintended sales and duplicate requests as guardrails. Record device and input method. Avoid asking “Did the missing receipt confuse you?” Ask what happened and what they would do next.

## Practice a decision

The following results are fictional. In a small study, four of six participants recover independently with a preserved selection. Two still misread whether the sale occurred. In the original flow, two of six recover independently. These observations suggest investigating the outcome message as well as selection preservation. They do not establish a reliable population effect.

Keep the selection-preservation proposal for another iteration. Add a clear pending, rejected or confirmed state and repeat the task with new participants. If the revised message causes people to retry a completed sale, stop and examine the transaction contract. If players already understand the outcome and difficulty comes from touch reach, prioritize target placement instead.

Record the decision, alternatives, evidence, uncertainty and owner. Revisit it after device testing and server-path verification. A discovery decision remains provisional while important assumptions are untested.

Further reading includes [Product Talk’s opportunity solution trees](https://www.producttalk.org/opportunity-solution-trees/) and the [Christensen Institute’s jobs-to-be-done overview](https://www.christenseninstitute.org/theory/jobs-to-be-done/).
