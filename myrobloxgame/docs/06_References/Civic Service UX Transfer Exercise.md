# Civic Service UX Transfer Exercise

## Open-reference self-check

The [concept diagnostic](../../../assets/ui_ux_study/research/diagnostic.cjs) covers 20 domains with two multiple-choice questions each. An open-reference pass through the questions returned 40/40. The guide and answer keys were available during review. The distractors are often easy to eliminate. This result provides limited evidence of recognition and cannot establish independent design ability.

Use the exercise below to practice making decisions under conflicting constraints. All service details and observations are fictional. Write your own response before reading the worked analysis.

## Brief

A city wants residents to report missed waste collections. Residents can currently call an office or submit an online form. A collection route may run late, and the operations team receives route updates at irregular intervals. A report creates a work item for staff. The service can accept anonymous reports with a location and collection date. Residents sometimes use shared devices or have a weak connection.

The team proposes three approaches.

| Approach | Experience | Operational concern |
| --- | --- | --- |
| A | Show a short form immediately. | Residents may report a route that is still running. |
| B | Show the latest route update before the form, with its timestamp and a way to continue. | Updates may be old or unavailable. |
| C | Require an account and show a personal report dashboard. | Account creation adds effort and excludes some residents. |

In a fictional paired study, 12 people tried A and B in counterbalanced order. Seven completed both tasks independently, one completed only A, three completed only B and one completed neither. Two people also interpreted an old route update as a guarantee. Staff have not yet checked whether duplicate reports can be merged reliably.

## Practice questions

1. State the resident’s goal and the staff goal. Identify what remains unknown.
2. Map the flow when a route update is recent, stale or unavailable. Include a lost submission response.
3. Compare the approaches using access, comprehension, operational effort and privacy.
4. Calculate independent success for A and B. Explain the paired evidence and its limits.
5. Choose a next iteration and define the evidence that could change your decision.

## Worked analysis

The resident needs to know whether a missed collection can be reported and whether the report was received. Staff need enough information to investigate the correct location and date. The cause of a missed pickup and the reliability of route updates remain uncertain.

For a recent update, show its timestamp and explain the reported route state. Keep reporting available when policy permits it. For stale or unavailable data, state that the current route state is unknown and allow the resident to continue. After a lost response, offer a way to check the same submission before sending another. The service needs a reliable request identifier and a defined retention period to support that check. Preserve entered details when recovery is possible.

A minimizes initial effort but provides little context. B adds context and requires careful handling of stale data. C can support a history but introduces account friction and additional personal data. Check whether a receipt code can support anonymous follow-up. Confirm what staff can actually retrieve before promising a status lookup.

A achieved 8/12 independent successes and B achieved 10/12. The difference is 2/12, or about 16.7 percentage points. Four pairs were discordant. The exact two-sided McNemar test gives p = 0.625 under the paired null. The small study supplies limited evidence about a difference. The two stale-update misunderstandings warrant investigation even if the overall success rate favors B. The sample cannot establish population rates or operational savings.

Test a revised B with explicit uncertainty and a visible reporting path. Include people with low bandwidth, assistive technology and varied language needs. Observe whether residents understand timestamps, submit once and recover from an unknown outcome. Ask staff to review duplicate handling and the information needed for triage. Consider A if route data is too unreliable to support a useful message. Revisit the choice if the extra step increases abandonment or staff cannot resolve duplicate reports.

## Review

Check whether your response distinguishes observations from hypotheses, preserves access during failure and explains who owns the next action. A reviewer can challenge your assumptions and propose a different decision. Practical feedback and real research remain necessary to assess design proficiency.
