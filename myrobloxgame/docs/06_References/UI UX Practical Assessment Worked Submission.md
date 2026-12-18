# UI/UX practical assessment worked submission

This is a worked response to the [practical assessment](../../../assets/ui_ux_study/research/practical-assessment.cjs). The scenarios and study numbers are fictional. The designs are proposals for review and have not been tested with participants.

## 1. Recover a delayed reservation

Keep the selected branch and pickup details visible throughout recovery.

```text
Ready → Submit with request ID → Pending
                                  ├─ confirmed → Receipt
                                  ├─ rejected  → Reason + edit options
                                  └─ timeout   → Outcome unknown
                                                   ↓ Check status
                                                Reconcile original ID
                                                   ├─ confirmed → Receipt
                                                   ├─ rejected  → Reason + edit
                                                   └─ pending/unavailable → Check again
```

The server records an account-scoped request ID and its payload atomically with the reservation outcome. Repeating the same ID and payload returns the recorded result; a changed payload with the same ID is rejected. On another device, the signed-in reader can find their pending requests or existing reservations. The server checks ownership and reconciles the original request before offering a new submission. A missing record alone is inconclusive while processing may still be in flight. Define retention and expiry with the service team before promising retry safety.

Show “Checking your request for [branch]” while pending. After timeout show “We couldn’t confirm the outcome yet. Check status before submitting again.” Confirmed receipts show the branch and pickup details. Rejections explain the reason and offer relevant edits. Announce status changes politely without moving focus. If a user explicitly opens recovery, focus its heading and return focus to the initiating control on close. Keep status checking available to keyboard and assistive technology users.

## 2. Design for a crowded screen

```text
Wide                           Compact
┌──────────────────────────┐   ┌──────────────────┐
│ Task heading             │   │ Task heading     │
├────────────┬─────────────┤   ├──────────────────┤
│ Options    │ Details     │   │ Options          │
│ ① → ②      │ ③ → fields  │   │ ① → ②            │
│            │             │   │ Details          │
│ scroll content together  │   │ ③ → fields       │
├────────────┴─────────────┤   │ scroll content   │
│ ④ Cancel   ⑤ Continue    │   ├──────────────────┤
└──────────────────────────┘   │ ④ Cancel         │
                               │ ⑤ Continue       │
                               └──────────────────┘
```

The numbers describe the intended reading and focus order. Selected options have a persistent indicator and programmatic selected state. Keyboard focus has a separate visible outline. Allow labels to wrap and controls to grow. Reserve space for the footer outside the scrolling content. If enlarged text leaves insufficient space, let the entire panel scroll in document order. Keep focused controls in view in both directions.

Check with long translated strings, 200% text enlargement and a narrow viewport. Tab and Shift+Tab through every control, including the last field and footer actions. Verify the focus indicator and control remain visible with the actual rendered footer, and confirm both actions remain reachable. Repeat with the supported keyboard and screen-reader combinations.

## 3. Interpret a mixed study

Assume all 10 assigned A participants were observed. A completed 8/10, or 80%. B completed 6/8 observed, or 75%, with 12 assigned and four outcomes missing. Across all assigned B participants, the possible completion rate ranges from 6/12 (50%) to 10/12 (83.3%). The corresponding B minus A difference ranges from −30 to +3.3 percentage points.

These bounds describe missing outcomes only. Sampling uncertainty remains, and the observed rates alone do not establish a causal effect. Retain A provisionally if a decision is needed now. Investigate why B outcomes are missing, verify assignment and outcome capture, and collect comparable follow-up evidence. Reconsider if a sufficiently precise comparison on the intended population supports B without unacceptable accessibility or recovery problems.

## 4. Choose a visual hierarchy

![Two proposed transit disruption layouts](../../../assets/ui_ux_study/research/transit-hierarchy-comparison.svg)

Layout A gives the new platform the largest type and groups the previous platform with it. Layout B uses a compact reading sequence and places the changed platform in the first row. Both label the delay as estimated and include its update time. Promotional content is subordinate and may be removed when space is scarce.

Test with travelers under realistic time pressure. Ask which platform to go to and what is known about the delay. Record correct platform choice, time to answer, mistaken choices and interpretation of the estimate. Include narrow displays and enlarged text. Prefer the layout that supports correct action consistently, then investigate any remaining errors before release.

## Evidence review

The state diagram, layout sketches and visual alternatives support proposal-level judgments. The arithmetic can be checked directly from the supplied counts. No rendered keyboard test, accessibility audit or traveler study has been performed for these proposals. Those checks are needed before claiming validated usability.
