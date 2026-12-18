# UI/UX transfer assessment — museum ticket exchanges

This fictional case tests design reasoning when several defensible choices compete. Write your answers before reading the worked response. The [study curriculum](UI%20UX%20Study%20Curriculum.md) links to the broader learning material.

## Brief

A museum lets visitors exchange a timed-entry ticket for another slot. Visitors may be on phones at the entrance. A slot can fill between review and confirmation. Exchanges retain the original ticket until the replacement is secured. Staff can help at the desk, but cannot see a visitor's unfinished selection.

Two proposals are available.

- A shows available slots immediately, with the current ticket above the list. Selecting a slot opens a review.
- B asks visitors to choose a day first, then shows slots and the current ticket on the review screen.

In a fictional study, A has 8 independent completions, 2 assisted completions, 1 failure and 1 unobserved outcome among 12 assigned. B has 9 independent completions, 2 failures and 1 unobserved outcome among 12 assigned. No randomization or participant characteristics are documented.

## Questions

1. Choose an option for the next prototype round. Explain a tradeoff and a condition that would reverse your choice.
2. Map the states when a selected slot fills during confirmation. Specify what happens to the original ticket and the information needed at the desk.
3. Write the review and failure messages. Explain how the layout handles a long localized date and keyboard navigation.
4. Interpret the study counts. State the denominators, the uncertainty and the next observation you would seek.
5. Define one accessibility check and one service check that could change your decision.

<details>
<summary>Worked response and review criteria</summary>

### 1. Provisional choice

Test A first because the current ticket remains visible while choosing a replacement. This may help visitors compare times. The immediate list could be crowded on a small screen. If visitors typically know their desired day and struggle to find it in the list, test B or a day filter within A. Observe the route to the desired slot and whether visitors understand which ticket is being exchanged.

### 2. Recovery

The server checks availability during confirmation and keeps the original ticket until the exchange commits. If the slot is gone, show the original ticket as still valid, preserve the requested day and offer available alternatives. If the response is lost, show an unknown outcome and reconcile the original request before a new exchange. A secure ticket reference can support the desk handoff. Do not expose a ticket reference to another account.

### 3. Content and focus

Review copy can read “Exchange Tuesday, 10:00 entry for Wednesday, 14:00?” with a visible museum time zone. Label the action “Confirm exchange” and provide “Back to slots.” On a confirmed availability rejection, say “Wednesday 14:00 is no longer available. Your Tuesday ticket is still valid. Choose another time.” Announce the status and put focus at a logical recovery point when the user navigates to the recovery view. Allow date labels to wrap and keep actions reachable at enlarged text sizes.

### 4. Evidence

A has 8/11 independent completions among observed outcomes and 8/12 confirmed independent completions among assigned visitors. With the missing outcome unresolved, the possible assigned completion rate is 8/12 to 9/12. B has 9/11 observed and a possible assigned rate of 9/12 to 10/12. Assisted completion is separate from independent success. Investigate missingness, assignment and participant differences. These figures cannot establish a causal advantage. Observe first-time visitors choosing and recovering from an unavailable slot.

### 5. Checks

Traverse the review and recovery flow with keyboard and a screen reader at narrow widths and enlarged text. Verify visible focus and understandable status announcements. For the service check, simulate a slot becoming unavailable and a lost response. Verify the original ticket remains valid after rejection, and a completed exchange can be reconciled without duplication. Confirm staff can locate the authorized record.

### Review

Look for explicit tradeoffs, preservation of the original ticket, unknown-outcome recovery, clear denominators and testable checks. Other choices can be defensible with evidence. A proposed study supplies no participant findings.

</details>

## Diagnostic limits

The existing 40-question diagnostic sampled 20 domains with two questions each. An assistant review answered all 40 correctly after seeing the prompts and options, and some answer explanations had already appeared in tool output. Several distractors were implausible. This is an aided review of basic recognition and provides weak evidence of independent design skill. Use this transfer case and independent critique to assess reasoning in a new context.
